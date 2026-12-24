import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../models/alert_settings.dart';
import '../models/deadline.dart';
import 'firestore_service.dart';
import 'notification_service.dart';

bool _shouldSyncForMessage(RemoteMessage message) {
  final dynamic type = message.data['type'];
  return type == 'new_deadline' || type == 'remind_pending';
}

Future<void> _syncPendingNotifications(String uid, {bool force = false}) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  final DocumentSnapshot<Map<String, dynamic>> userDoc =
      await db.collection('users').doc(uid).get();
  final AlertSettings settings = AlertSettings.fromMap(userDoc.data());
  final QuerySnapshot<Map<String, dynamic>> deadlinesSnap =
      await db.collection('users').doc(uid).collection('deadlines').get();
  final List<Deadline> deadlines =
      deadlinesSnap.docs.map(Deadline.fromFirestore).toList();

  await NotificationService.instance.init();
  await NotificationService.instance.syncAll(
    deadlines,
    settings,
    force: force,
  );
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    debugPrint('FCM background message: ${message.data}');
    if (!_shouldSyncForMessage(message)) return;

    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await _syncPendingNotifications(
      uid,
      force: message.data['type'] == 'remind_pending',
    );
  } catch (err) {
    debugPrint('FCM background handler error: $err');
  }
}

class MessagingService {
  MessagingService._();

  static final MessagingService instance = MessagingService._();

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  String? _activeUid;

  bool get _isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  void registerBackgroundHandler() {
    if (!_isSupported) return;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  Future<void> init(String uid) async {
    if (!_isSupported) return;
    if (_activeUid == uid && _tokenRefreshSub != null) return;

    final FirebaseMessaging messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();

    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = messaging.onTokenRefresh.listen(
      (String token) => unawaited(_saveToken(uid, token)),
      onError: (Object err) => debugPrint('FCM token refresh error: $err'),
    );

    await _foregroundSub?.cancel();
    _foregroundSub = FirebaseMessaging.onMessage.listen(
      (RemoteMessage message) {
        debugPrint('FCM foreground message: ${message.data}');
        if (!_shouldSyncForMessage(message)) return;
        unawaited(
          _syncPendingNotifications(
            uid,
            force: message.data['type'] == 'remind_pending',
          ).catchError((Object err) {
            debugPrint('FCM foreground sync error: $err');
          }),
        );
      },
    );

    try {
      final String? token = await messaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('FCM getToken() returned null/empty for uid=$uid');
        return;
      }
      await _saveToken(uid, token);
      _activeUid = uid;
    } catch (err) {
      debugPrint('FCM init error for uid=$uid: $err');
    }
  }

  Future<void> _saveToken(String uid, String token) async {
    try {
      await FirestoreService().saveFcmToken(uid, token);
      debugPrint('FCM token saved for uid=$uid');
    } catch (err) {
      debugPrint('FCM token write failed for uid=$uid: $err');
    }
  }
}
