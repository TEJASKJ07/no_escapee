import 'package:flutter/material.dart';

import '../models/deadline.dart';

class DeadlineCard extends StatelessWidget {
  final Deadline deadline;
  final DateTime now;
  final VoidCallback onToggleDone;
  final VoidCallback? onTap;

  const DeadlineCard({
    super.key,
    required this.deadline,
    required this.now,
    required this.onToggleDone,
    this.onTap,
  });

  Color get _accentColor {
    if (deadline.isDone) return const Color(0xFF3E4556);
    if (deadline.isOverdueAt(now) ||
        deadline.priority == DeadlinePriority.critical) {
      return const Color(0xFFFF5A5F);
    }
    if (deadline.priority == DeadlinePriority.high) {
      return const Color(0xFFF5A623);
    }
    return const Color(0xFF38BDF8);
  }

  Color get _sourceTint {
    switch (deadline.source) {
      case DeadlineSource.lms:
        return const Color(0xFF60A5FA);
      case DeadlineSource.teams:
        return const Color(0xFFA78BFA);
      case DeadlineSource.turnitin:
        return const Color(0xFFFB7185);
    }
  }

  @override
  Widget build(BuildContext context) {
    final overdue = deadline.isOverdueAt(now);
    final showAlarm =
        !deadline.isDone &&
        (overdue || deadline.priority == DeadlinePriority.critical);

    return Container(
      decoration: BoxDecoration(
        color: deadline.isDone
            ? const Color(0xFF13161C)
            : const Color(0xFF171A21),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: overdue ? const Color(0x66FF5A5F) : const Color(0xFF262B38),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 4, color: _accentColor),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        onPressed: onToggleDone,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          deadline.isDone
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: deadline.isDone
                              ? const Color(0xFF22C55E)
                              : _accentColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    deadline.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: deadline.isDone
                                          ? const Color(0xFF6B7280)
                                          : const Color(0xFFF3F4F6),
                                      decoration: deadline.isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                ),
                                if (showAlarm)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 6),
                                    child: Icon(
                                      Icons.notifications_active,
                                      size: 16,
                                      color: Color(0xFFFF5A5F),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              deadline.course,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF9CA3AF),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _Badge(
                                  text: deadline.source.label,
                                  color: _sourceTint,
                                ),
                                _Badge(
                                  text: deadline.remainingLabel(now),
                                  color: deadline.isDone
                                      ? const Color(0xFF6B7280)
                                      : _accentColor,
                                ),
                                Text(
                                  deadline.dueLabel,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;

  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
