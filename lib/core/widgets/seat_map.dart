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
    final effectiveRows = hall.rows > 0 ? hall.rows : 6;
    final effectiveSeatsPerRow = hall.seatsPerRow > 0 ? hall.seatsPerRow : 10;
    const seatSize = 30.0;
    const labelWidth = 24.0;

    return Column(
      children: [
        const _ScreenGlow(),
        const SizedBox(height: 16),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int r = 0; r < effectiveRows; r++) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3.5),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: labelWidth,
                                  child: Text(
                                    rowLabel(r),
                                    style: const TextStyle(
                                      color: AppColors.gold,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                for (int c = 0; c < effectiveSeatsPerRow; c++) ...[
                                  _Seat(
                                    id: '${rowLabel(r)}${c + 1}',
                                    size: seatSize,
                                    booked: booked.contains('${rowLabel(r)}${c + 1}'),
                                    selected: selected.contains('${rowLabel(r)}${c + 1}'),
                                    onToggle: onToggle,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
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
    final Color color;
    final Color borderColor;
    final Color iconColor;

    if (booked) {
      color = const Color(0xFF2A2533);
      borderColor = const Color(0xFF3D3648);
      iconColor = const Color(0xFF55505E);
    } else if (selected) {
      color = AppColors.gold;
      borderColor = AppColors.goldLight;
      iconColor = const Color(0xFF1A1206);
    } else {
      // Available seat — clearly visible
      color = const Color(0xFF2C2640);
      borderColor = const Color(0xFF5A5070);
      iconColor = const Color(0xFFB0A5C0);
    }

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
            border: Border.all(color: borderColor, width: 1.2),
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
              id.replaceAll(RegExp(r'[^0-9]'), ''),
              style: TextStyle(
                fontSize: size < 22 ? 8 : 10,
                fontWeight: FontWeight.w700,
                color: iconColor,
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
        _LegendDot(color: Color(0xFF2C2640), label: 'Open'),
        SizedBox(width: 16),
        _LegendDot(color: AppColors.gold, label: 'Yours'),
        SizedBox(width: 16),
        _LegendDot(color: Color(0xFF2A2533), label: 'Taken'),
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
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: color == AppColors.gold
                  ? AppColors.goldLight
                  : const Color(0xFF5A5070),
              width: 1.2,
            ),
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
