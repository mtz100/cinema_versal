import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/booking_model.dart';
import '../../../services/booking_service.dart';

class AdminBookingsScreen extends StatelessWidget {
  const AdminBookingsScreen({super.key});

  Future<void> _cancel(BuildContext context, BookingModel booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Text(
          '${booking.movieTitle}\nSeats ${booking.seats.join(', ')} will be released.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await BookingService().cancelBooking(booking);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'), backgroundColor: AppColors.error),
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
        final bookings = snapshot.data!;
        if (bookings.isEmpty) {
          return const EmptyState(
            icon: Icons.confirmation_number_outlined,
            title: 'No bookings yet',
            message: 'Guest tickets will show up in this list.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final booking = bookings[index];
            final seats = [...booking.seats]..sort();
            final upcoming = booking.showtimeDateTime.isAfter(DateTime.now());
            return Card(
              child: ListTile(
                title: Text(booking.movieTitle),
                subtitle: Text(
                  '${booking.cinemaName} · ${booking.hallName}\n'
                  '${AppFormat.dateTime(booking.showtimeDateTime)}\n'
                  'Seats ${seats.join(', ')} · ${AppFormat.money(booking.totalPrice)}',
                ),
                isThreeLine: true,
                trailing: upcoming
                    ? IconButton(
                        tooltip: 'Cancel booking',
                        icon: const Icon(Icons.cancel_outlined),
                        color: AppColors.error,
                        onPressed: () => _cancel(context, booking),
                      )
                    : const Text(
                        'Past',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
              ),
            );
          },
        );
      },
    );
  }
}
