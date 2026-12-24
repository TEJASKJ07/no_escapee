import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../models/deadline.dart';
import '../theme/horizon_theme.dart';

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

  Color get _statusColor {
    if (deadline.isDone) return HorizonColors.sage;
    if (deadline.isOverdueAt(now) ||
        deadline.priority == DeadlinePriority.critical) {
      return HorizonColors.terracotta;
    }
    if (deadline.priority == DeadlinePriority.high) {
      return HorizonColors.apricot;
    }
    return HorizonColors.slateSoft;
  }

  @override
  Widget build(BuildContext context) {
    final bool overdue = deadline.isOverdueAt(now);
    final Color surfaceColor = deadline.isDone
        ? HorizonColors.creamLight.withValues(alpha: 0.48)
        : HorizonColors.creamLight.withValues(alpha: 0.78);
    final Color borderColor = overdue
        ? HorizonColors.terracotta.withValues(alpha: 0.48)
        : Colors.white.withValues(alpha: 0.52);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x14131E23),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 14, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: onToggleDone,
                      icon: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: deadline.isDone
                              ? HorizonColors.slate
                              : Colors.white.withValues(alpha: 0.35),
                          border: Border.all(
                            color: deadline.isDone
                                ? HorizonColors.slate
                                : _statusColor,
                            width: 1.8,
                          ),
                        ),
                        child: deadline.isDone
                            ? const Icon(
                                Icons.check,
                                size: 14,
                                color: HorizonColors.inkLight,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            deadline.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: deadline.isDone
                                  ? HorizonColors.inkMuted
                                  : HorizonColors.inkDark,
                              decoration: deadline.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${deadline.course}  ·  ${deadline.source.label}  ·  ${deadline.dueLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: HorizonColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        deadline.remainingLabel(now),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
