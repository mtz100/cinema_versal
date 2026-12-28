import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/ticket_pass_modal.dart';
import '../../../models/booking_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/booking_service.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  String _filter = 'upcoming'; // upcoming, past, all

  Future<void> _cancel(
    BuildContext context,
    BookingModel booking,
    String userId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel tickets?'),
        content: Text(
          'Cancel seats ${booking.seats.join(', ')} for ${booking.movieTitle}?\n'
          'Seats will be immediately released.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Tickets'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await BookingService().cancelBooking(booking, requestingUserId: userId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking cancelled. Seats are released.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
          eyebrow: 'Your Night Out',
          title: 'My Tickets',
          subtitle: 'Present your digital QR pass at the cinema entrance.',
        ),
        // Filter tabs
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Row(
            children: [
              _filterChip('Upcoming', 'upcoming'),
              const SizedBox(width: 8),
              _filterChip('Past', 'past'),
              const SizedBox(width: 8),
              _filterChip('All Passes', 'all'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<List<BookingModel>>(
            stream: BookingService().watchUserBookings(user.uid),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return EmptyState(
                  icon: Icons.error_outline,
                  title: 'Tickets unavailable',
                  message: '${snapshot.error}',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final allBookings = snapshot.data!;
              final now = DateTime.now();

              var bookings = allBookings;
              if (_filter == 'upcoming') {
                bookings = bookings
                    .where((b) => b.showtimeDateTime.isAfter(now))
                    .toList();
              } else if (_filter == 'past') {
                bookings = bookings
                    .where((b) => !b.showtimeDateTime.isAfter(now))
                    .toList();
              }

              if (bookings.isEmpty) {
                return EmptyState(
                  icon: Icons.confirmation_number_outlined,
                  title: _filter == 'upcoming'
                      ? 'No upcoming tickets'
                      : 'No tickets found',
                  message: 'Book a showtime and your digital VIP ticket pass will land here.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                itemCount: bookings.length,
                separatorBuilder: (_, _) => const SizedBox(height: 18),
                itemBuilder: (context, index) {
                  return _CinemaTicketCard(
                    booking: bookings[index],
                    onCancel: () => _cancel(context, bookings[index], user.uid),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, String value) {
    final selected = _filter == value;
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        color: selected ? Colors.black : AppColors.textPrimary,
      ),
      backgroundColor: AppColors.surfaceHigh,
      selectedColor: AppColors.gold,
      side: BorderSide(color: selected ? AppColors.gold : AppColors.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}

class _CinemaTicketCard extends StatelessWidget {
  final BookingModel booking;
  final VoidCallback onCancel;

  const _CinemaTicketCard({required this.booking, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final upcoming = booking.showtimeDateTime.isAfter(DateTime.now());
    final seats = [...booking.seats]..sort();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF16131D),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: upcoming
              ? AppColors.gold.withValues(alpha: 0.45)
              : AppColors.outline,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (upcoming ? AppColors.gold : Colors.black).withValues(
              alpha: 0.12,
            ),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top Ticket Section
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withValues(alpha: 0.15),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Icon(
                        Icons.theaters_rounded,
                        color: AppColors.gold,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.movieTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${booking.cinemaName} · ${booking.hallName}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: upcoming
                            ? AppColors.gold.withValues(alpha: 0.18)
                            : Colors.white10,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: upcoming
                              ? AppColors.gold.withValues(alpha: 0.4)
                              : Colors.transparent,
                        ),
                      ),
                      child: Text(
                        upcoming ? 'UPCOMING' : 'PAST',
                        style: TextStyle(
                          color: upcoming
                              ? AppColors.gold
                              : AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: AppColors.gold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AppFormat.dateTime(booking.showtimeDateTime),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      AppFormat.money(booking.totalPrice),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.gold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Perforated Divider with Cutout Notches
          const _TicketCutoutDivider(),

          // Bottom Ticket Section
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final seat in seats)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            seat,
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: AppColors.gold,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => TicketPassModal.show(context, booking),
                  icon: const Icon(Icons.qr_code, size: 18),
                  label: const Text(
                    'QR Pass',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                if (upcoming) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Cancel booking',
                    icon: const Icon(Icons.close, color: AppColors.error),
                    onPressed: onCancel,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketCutoutDivider extends StatelessWidget {
  const _TicketCutoutDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Dashed line
          LayoutBuilder(
            builder: (context, constraints) {
              const dashWidth = 5.0;
              const dashSpace = 4.0;
              final width = constraints.maxWidth - 36;
              final count = (width / (dashWidth + dashSpace)).floor();
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  count,
                  (_) => Container(
                    width: dashWidth,
                    height: 1.2,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    color: Colors.white24,
                  ),
                ),
              );
            },
          ),
          // Left cutout notch
          Positioned(
            left: -10,
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: Color(0xFF07060B),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Right cutout notch
          Positioned(
            right: -10,
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: Color(0xFF07060B),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
