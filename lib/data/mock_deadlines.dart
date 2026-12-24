import '../models/deadline.dart';

List<Deadline> buildMockDeadlines() {
  final now = DateTime.now();
  return [
    Deadline(
      id: 'm1',
      title: 'OS Lab Record Submission',
      course: 'Operating Systems',
      source: DeadlineSource.turnitin,
      dueAt: now.subtract(const Duration(minutes: 42)),
      priority: DeadlinePriority.critical,
      notificationId: 1001,
    ),
    Deadline(
      id: 'm2',
      title: 'DBMS Normalization Quiz',
      course: 'Database Systems',
      source: DeadlineSource.lms,
      dueAt: now.add(const Duration(hours: 1, minutes: 35)),
      priority: DeadlinePriority.critical,
      notificationId: 1002,
    ),
    Deadline(
      id: 'm3',
      title: 'Probability Assignment 3',
      course: 'Probability & Stats',
      source: DeadlineSource.teams,
      dueAt: now.add(const Duration(hours: 8)),
      priority: DeadlinePriority.high,
      notificationId: 1003,
    ),
    Deadline(
      id: 'm4',
      title: 'DSA Weekly Problem Set',
      course: 'Data Structures',
      source: DeadlineSource.teams,
      dueAt: now.add(const Duration(days: 1, hours: 3)),
      priority: DeadlinePriority.high,
      notificationId: 1004,
    ),
    Deadline(
      id: 'm5',
      title: 'Networks Case Study',
      course: 'Computer Networks',
      source: DeadlineSource.lms,
      dueAt: now.add(const Duration(days: 2, hours: 4)),
      priority: DeadlinePriority.normal,
      notificationId: 1005,
    ),
    Deadline(
      id: 'm6',
      title: 'Technical Writing Draft',
      course: 'Technical English',
      source: DeadlineSource.turnitin,
      dueAt: now.subtract(const Duration(hours: 5)),
      priority: DeadlinePriority.normal,
      isDone: true,
      notificationId: 1006,
    ),
  ];
}
