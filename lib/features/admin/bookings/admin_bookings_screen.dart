import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/ticket_pass_modal.dart';
import '../../../models/booking_model.dart';
import '../../../services/booking_service.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _filter = 'all'; // all, upcoming, past

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _cancel(BuildContext context, BookingModel booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Text(
          'Movie: ${booking.movieTitle}\n'
          'Seats: ${booking.seats.join(', ')}\n\n'
          'These seats will be released back to the hall.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await BookingService().cancelBooking(booking);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking cancelled successfully'),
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

  void _showQrValidatorDialog(
    BuildContext context,
    List<BookingModel> bookings,
  ) {
    final codeCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.qr_code_scanner, color: AppColors.gold),
            SizedBox(width: 10),
            Text('Validate Ticket Pass'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the Ticket ID or scan payload to verify booking authenticity:',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: codeCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'e.g. CV-TICKET:... or Booking ID',
                prefixIcon: Icon(Icons.confirmation_number_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              final raw = codeCtrl.text.trim();
              if (raw.isEmpty) return;
              Navigator.pop(ctx);
              _verifyTicket(raw, bookings);
            },
            child: const Text('Verify Pass'),
          ),
        ],
      ),
    );
  }

  void _verifyTicket(String query, List<BookingModel> bookings) {
    // Look up booking by full ID, prefix, or within QR string
    final match = bookings.where((b) {
      if (b.id.isEmpty) return false;
      // QR payload format: CV-TICKET:<bookingId>-<showtimeId>-<seats>
      return query == b.id || query.startsWith('CV-TICKET:${b.id}-');
    }).firstOrNull;

    if (match != null) {
      final isUpcoming = match.showtimeDateTime.isAfter(DateTime.now());
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Icon(
            isUpcoming ? Icons.check_circle : Icons.warning_amber_rounded,
            color: isUpcoming ? AppColors.success : AppColors.gold,
            size: 48,
          ),
          title: Text(isUpcoming ? 'VALID TICKET' : 'EXPIRED / PAST TICKET'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Film: ${match.movieTitle}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text('Cinema: ${match.cinemaName} (${match.hallName})'),
              const SizedBox(height: 4),
              Text('Time: ${AppFormat.dateTime(match.showtimeDateTime)}'),
              const SizedBox(height: 4),
              Text(
                'Seats: ${match.seats.join(", ")}',
                style: const TextStyle(color: AppColors.gold),
              ),
              const SizedBox(height: 4),
              Text('Total Paid: ${AppFormat.money(match.totalPrice)}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                TicketPassModal.show(context, match);
              },
              child: const Text('View Pass'),
            ),
          ],
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.cancel, color: AppColors.error, size: 48),
          title: const Text('TICKET NOT FOUND'),
          content: const Text(
            'No active booking matched this ticket code or QR payload. Please verify the code or check with the guest.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BookingModel>>(
      stream: BookingService().watchAllBookings(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.error_outline,
            title: 'Bookings unavailable',
            message: '${snapshot.error}',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final allBookings = snapshot.data!;

        var bookings = allBookings;
        // Search filter
        final q = _searchCtrl.text.trim().toLowerCase();
        if (q.isNotEmpty) {
          bookings = bookings.where((b) {
            return b.movieTitle.toLowerCase().contains(q) ||
                b.cinemaName.toLowerCase().contains(q) ||
                b.hallName.toLowerCase().contains(q) ||
                b.id.toLowerCase().contains(q) ||
                b.seats.any((s) => s.toLowerCase().contains(q));
          }).toList();
        }

        // Status filter
        final now = DateTime.now();
        if (_filter == 'upcoming') {
          bookings = bookings
              .where((b) => b.showtimeDateTime.isAfter(now))
              .toList();
        } else if (_filter == 'past') {
          bookings = bookings
              .where((b) => !b.showtimeDateTime.isAfter(now))
              .toList();
        }

        return Column(
          children: [
            // Header Bar with Validator & Search
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Search tickets by movie, ID, seat...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.all(14),
                        ),
                        icon: const Icon(Icons.qr_code_scanner),
                        tooltip: 'Validate QR Pass',
                        onPressed: () =>
                            _showQrValidatorDialog(context, allBookings),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Filter tabs
                  Row(
                    children: [
                      _filterChip('All (${allBookings.length})', 'all'),
                      const SizedBox(width: 8),
                      _filterChip(
                        'Upcoming (${allBookings.where((b) => b.showtimeDateTime.isAfter(now)).length})',
                        'upcoming',
                      ),
                      const SizedBox(width: 8),
                      _filterChip(
                        'Past (${allBookings.where((b) => !b.showtimeDateTime.isAfter(now)).length})',
                        'past',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Bookings List
            Expanded(
              child: bookings.isEmpty
                  ? const EmptyState(
                      icon: Icons.confirmation_number_outlined,
                      title: 'No bookings found',
                      message: 'Guest tickets will appear in this list.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: bookings.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final booking = bookings[index];
                        final seats = [...booking.seats]..sort();
                        final upcoming = booking.showtimeDateTime.isAfter(now);

                        return Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: upcoming
                                  ? AppColors.gold.withValues(alpha: 0.3)
                                  : AppColors.outline,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.15,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.theaters_rounded,
                                        color: AppColors.gold,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            booking.movieTitle,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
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
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: upcoming
                                            ? AppColors.success.withValues(
                                                alpha: 0.15,
                                              )
                                            : Colors.white10,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        upcoming ? 'UPCOMING' : 'PAST',
                                        style: TextStyle(
                                          color: upcoming
                                              ? AppColors.success
                                              : AppColors.textSecondary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(height: 1),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      AppFormat.dateTime(
                                        booking.showtimeDateTime,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      AppFormat.money(booking.totalPrice),
                                      style: const TextStyle(
                                        color: AppColors.gold,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final seat in seats)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.gold.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          seat,
                                          style: const TextStyle(
                                            color: AppColors.gold,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.gold,
                                        side: BorderSide(
                                          color: AppColors.gold.withValues(
                                            alpha: 0.5,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      onPressed: () => TicketPassModal.show(
                                        context,
                                        booking,
                                      ),
                                      icon: const Icon(Icons.qr_code, size: 16),
                                      label: const Text('View Pass'),
                                    ),
                                    const Spacer(),
                                    if (upcoming)
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.error,
                                        ),
                                        onPressed: () =>
                                            _cancel(context, booking),
                                        icon: const Icon(
                                          Icons.cancel_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Cancel Booking'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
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
