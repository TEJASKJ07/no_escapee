import 'package:cloud_firestore/cloud_firestore.dart';

enum DeadlineSource {
  lms('LMS'),
  teams('Teams'),
  turnitin('Turnitin');

  final String label;
  const DeadlineSource(this.label);
}

enum DeadlinePriority {
  critical('Critical'),
  high('High'),
  normal('Normal');

  final String label;
  const DeadlinePriority(this.label);
}

class Deadline {
  final String id;
  final String title;
  final String course;
  final DeadlineSource source;
  final DateTime dueAt;
  final DeadlinePriority priority;
  final bool isDone;
  final int notificationId;

  const Deadline({
    required this.id,
    required this.title,
    required this.course,
    required this.source,
    required this.dueAt,
    required this.priority,
    this.isDone = false,
    required this.notificationId,
  });

  Deadline copyWith({
    String? title,
    String? course,
    DeadlineSource? source,
    DateTime? dueAt,
    DeadlinePriority? priority,
    bool? isDone,
  }) {
    return Deadline(
      id: id,
      title: title ?? this.title,
      course: course ?? this.course,
      source: source ?? this.source,
      dueAt: dueAt ?? this.dueAt,
      priority: priority ?? this.priority,
      isDone: isDone ?? this.isDone,
      notificationId: notificationId,
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'title': title,
      'course': course,
      'source': source.name,
      'dueAt': Timestamp.fromDate(dueAt),
      'priority': priority.name,
      'isDone': isDone,
      'notificationId': notificationId,
    };
  }

  factory Deadline.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final Timestamp? ts = data['dueAt'] as Timestamp?;
    return Deadline(
      id: doc.id,
      title: (data['title'] as String?) ?? 'Untitled Deadline',
      course: (data['course'] as String?) ?? 'General',
      source: DeadlineSource.values.firstWhere(
        (DeadlineSource s) => s.name == data['source'],
        orElse: () => DeadlineSource.lms,
      ),
      dueAt: ts?.toDate() ?? DateTime.now(),
      priority: DeadlinePriority.values.firstWhere(
        (DeadlinePriority p) => p.name == data['priority'],
        orElse: () => DeadlinePriority.normal,
      ),
      isDone: (data['isDone'] as bool?) ?? false,
      notificationId:
          (data['notificationId'] as num?)?.toInt() ?? doc.id.hashCode.abs(),
    );
  }

  bool isOverdueAt(DateTime now) => !isDone && now.isAfter(dueAt);

  String remainingLabel(DateTime now) {
    if (isDone) return 'Done';
    final Duration diff = dueAt.difference(now);
    if (diff.isNegative) {
      final Duration abs = diff.abs();
      if (abs.inDays >= 1) {
        return 'Overdue ${abs.inDays}d ${abs.inHours % 24}h';
      }
      if (abs.inHours >= 1) {
        return 'Overdue ${abs.inHours}h ${abs.inMinutes % 60}m';
      }
      final int mins = abs.inMinutes < 1 ? 1 : abs.inMinutes;
      return 'Overdue ${mins}m';
    }
    if (diff.inDays >= 1) {
      return 'Due in ${diff.inDays}d ${diff.inHours % 24}h';
    }
    if (diff.inHours >= 1) {
      return 'Due in ${diff.inHours}h ${diff.inMinutes % 60}m';
    }
    if (diff.inMinutes < 1) return 'Due now';
    return 'Due in ${diff.inMinutes}m';
  }

  String get dueLabel {
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final int h = dueAt.hour % 12 == 0 ? 12 : dueAt.hour % 12;
    final String m = dueAt.minute.toString().padLeft(2, '0');
    final String period = dueAt.hour >= 12 ? 'PM' : 'AM';
    return '${months[dueAt.month - 1]} ${dueAt.day}, $h:$m $period';
  }
}