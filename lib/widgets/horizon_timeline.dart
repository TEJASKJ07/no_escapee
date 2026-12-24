import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../models/deadline.dart';
import '../theme/horizon_theme.dart';

class HorizonTimeline extends StatelessWidget {
  final List<Deadline> items;
  final DateTime now;
  final ValueChanged<Deadline> onToggleDone;
  final ValueChanged<Deadline> onTap;

  const HorizonTimeline({
    super.key,
    required this.items,
    required this.now,
    required this.onToggleDone,
    required this.onTap,
  });

  Color _dotColor(Deadline d) {
    if (d.isDone) return HorizonColors.sage;
    if (d.isOverdueAt(now) || d.priority == DeadlinePriority.critical) {
      return HorizonColors.terracotta;
    }
    if (d.priority == DeadlinePriority.high) {
      return HorizonColors.apricot;
    }
    return HorizonColors.slateSoft;
  }

  String _timeOnly(DateTime dt) {
    final int h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final String m = dt.minute.toString().padLeft(2, '0');
    final String period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m\n$period';
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: HorizonColors.creamLight.withValues(alpha: 0.70),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.50)),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x16131E23),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: List<Widget>.generate(items.length, (int i) {
              final Deadline item = items[i];
              final bool isFirst = i == 0;
              final bool isLast = i == items.length - 1;
              final Color nodeColor = _dotColor(item);

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 48,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _timeOnly(item.dueAt),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                            color: HorizonColors.slate,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 24,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          if (!isFirst)
                            Positioned(
                              top: 0,
                              height: 22,
                              child: SizedBox(
                                width: 1.2,
                                child: ColoredBox(
                                  color: HorizonColors.slate.withValues(
                                    alpha: 0.22,
                                  ),
                                ),
                              ),
                            ),
                          if (!isLast)
                            Positioned(
                              top: 22,
                              bottom: 0,
                              child: SizedBox(
                                width: 1.2,
                                child: ColoredBox(
                                  color: HorizonColors.slate.withValues(
                                    alpha: 0.22,
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            top: 14,
                            child: GestureDetector(
                              onTap: () => onToggleDone(item),
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: nodeColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: HorizonColors.creamLight,
                                    width: 2.2,
                                  ),
                                ),
                                child: item.isDone
                                    ? const Icon(
                                        Icons.check,
                                        size: 9,
                                        color: HorizonColors.inkLight,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                        child: Material(
                          color: item.isDone
                              ? Colors.white.withValues(alpha: 0.30)
                              : Colors.white.withValues(alpha: 0.56),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: () => onTap(item),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.60),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.source.label.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.0,
                                            color: HorizonColors.slateSoft,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        item.remainingLabel(now),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: nodeColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: item.isDone
                                          ? HorizonColors.inkMuted
                                          : HorizonColors.inkDark,
                                      decoration: item.isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.course,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: HorizonColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
