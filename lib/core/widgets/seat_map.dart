import 'package:flutter/material.dart';

import '../../models/hall_model.dart';
import '../theme/app_colors.dart';

class SeatMap extends StatelessWidget {
  final HallModel hall;
  final Set<String> booked;
  final Set<String> selected;
  final ValueChanged<String>? onToggle;

  const SeatMap({
    super.key,
    required this.hall,
    required this.booked,
    required this.selected,
    this.onToggle,
  });

  static String rowLabel(int index) {
    if (index >= 0 && index < 26) return String.fromCharCode(65 + index);
    return 'R${index + 1}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _ScreenGlow(),
        const SizedBox(height: 18),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final labelWidth = 22.0;
              final gap = 4.0;
              final available = constraints.maxWidth - 32 - labelWidth;
              final seat = ((available - gap * hall.seatsPerRow) / hall.seatsPerRow)
                  .clamp(16.0, 34.0);
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: hall.rows,
                itemBuilder: (context, rowIndex) {
                  final row = rowLabel(rowIndex);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: labelWidth,
                          child: Text(
                            row,
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        for (var col = 0; col < hall.seatsPerRow; col++)
                          _Seat(
                            id: '$row${col + 1}',
                            size: seat,
                            booked: booked.contains('$row${col + 1}'),
                            selected: selected.contains('$row${col + 1}'),
                            onToggle: onToggle,
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Seat extends StatelessWidget {
  final String id;
  final double size;
  final bool booked;
  final bool selected;
  final ValueChanged<String>? onToggle;

  const _Seat({
    required this.id,
    required this.size,
    required this.booked,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final color = booked
        ? const Color(0xFF3A3542)
        : selected
        ? AppColors.gold
        : AppColors.surfaceHigh;
    final border = selected
        ? AppColors.gold
        : booked
        ? Colors.transparent
        : AppColors.outline;

    return Padding(
      padding: const EdgeInsets.all(2),
      child: GestureDetector(
        onTap: booked || onToggle == null ? null : () => onToggle!(id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: border),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.35),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              '${int.tryParse(id.replaceAll(RegExp(r'[A-Z]|R'), '')) ?? ''}',
              style: TextStyle(
                fontSize: size < 22 ? 8 : 10,
                fontWeight: FontWeight.w700,
                color: selected ? const Color(0xFF1A1206) : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScreenGlow extends StatelessWidget {
  const _ScreenGlow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 0),
      child: Column(
        children: [
          Container(
            height: 10,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(80),
              ),
              gradient: LinearGradient(
                colors: [
                  AppColors.gold.withValues(alpha: 0.05),
                  AppColors.gold,
                  AppColors.gold.withValues(alpha: 0.05),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.45),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'SCREEN',
            style: TextStyle(
              color: AppColors.textSecondary,
              letterSpacing: 6,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class SeatLegend extends StatelessWidget {
  const SeatLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _LegendDot(color: AppColors.surfaceHigh, label: 'Open'),
        SizedBox(width: 16),
        _LegendDot(color: AppColors.gold, label: 'Yours'),
        SizedBox(width: 16),
        _LegendDot(color: Color(0xFF3A3542), label: 'Taken'),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
