import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'services/auth_service.dart';
import 'services/messaging_service.dart';
import 'services/notification_service.dart';
import 'theme/horizon_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MessagingService.instance.registerBackgroundHandler();
  runApp(const NoEscapeeBootstrap());
}

class NoEscapeeBootstrap extends StatefulWidget {
  const NoEscapeeBootstrap({super.key});

  @override
  State<NoEscapeeBootstrap> createState() => _NoEscapeeBootstrapState();
}

class _NoEscapeeBootstrapState extends State<NoEscapeeBootstrap> {
  String _status = 'Initializing Firebase...';
  String? _uid;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_boot());
  }

  Future<void> _boot() async {
    setState(() {
      _error = null;
      _status = 'Initializing Firebase...';
    });

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;
      setState(() => _status = 'Signing in...');

      final String uid = await AuthService().ensureSignedIn().timeout(
        const Duration(seconds: 10),
      );

      if (!mounted) return;
      setState(() => _status = 'Initializing notifications...');
      await NotificationService.instance.init();
      unawaited(MessagingService.instance.init(uid));

      if (!mounted) return;
      setState(() => _uid = uid);
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = err.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? uid = _uid;
    if (uid != null) {
      return NoEscapeeApp(uid: uid);
    }

    return MaterialApp(
      title: 'NoEscapee',
      debugShowCheckedModeBanner: false,
      theme: buildHorizonTheme(),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _error != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SelectableText(
                        'Failed at: $_status\n\n$_error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: HorizonColors.terracotta),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => unawaited(_boot()),
                        child: const Text('Retry'),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(
                        _status,
                        style: const TextStyle(color: HorizonColors.inkDark),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class NoEscapeeApp extends StatelessWidget {
  final String uid;

  const NoEscapeeApp({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NoEscapee',
      debugShowCheckedModeBanner: false,
      theme: buildHorizonTheme(),
      home: HomeScreen(uid: uid),
    );
  }
}
