import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/seat_map.dart';
import '../../../models/booking_model.dart';
import '../../../models/hall_model.dart';
import '../../../models/showtime_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/booking_service.dart';
import '../../../services/cinema_service.dart';

class SeatSelectionScreen extends StatefulWidget {
  final ShowtimeModel showtime;

  const SeatSelectionScreen({super.key, required this.showtime});

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  final Set<String> _selectedSeats = {};
  final BookingService _service = BookingService();
  bool _saving = false;

  void _toggleSeat(String seatId, List<String> bookedSeats) {
    if (bookedSeats.contains(seatId) || _saving) return;
    setState(() {
      if (_selectedSeats.contains(seatId)) {
        _selectedSeats.remove(seatId);
      } else {
        _selectedSeats.add(seatId);
      }
    });
  }

  Future<void> _confirmBooking() async {
    if (_selectedSeats.isEmpty || _saving) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final seats = _selectedSeats.toList()..sort();
    final total = seats.length * widget.showtime.price;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm tickets'),
        content: Text(
          '${widget.showtime.movieTitle}\n'
          '${widget.showtime.cinemaName} · ${widget.showtime.hallName}\n'
          '${AppFormat.dateTime(widget.showtime.dateTime)}\n\n'
          'Seats: ${seats.join(', ')}\n'
          'Total: ${AppFormat.money(total)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Back'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Pay & book'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      final booking = BookingModel(
        userId: user.uid,
        showtimeId: widget.showtime.id,
        movieTitle: widget.showtime.movieTitle,
        cinemaName: widget.showtime.cinemaName,
        hallName: widget.showtime.hallName,
        showtimeDateTime: widget.showtime.dateTime,
        seats: seats,
        totalPrice: total,
        createdAt: DateTime.now(),
      );
      await _service.bookSeats(
        showtimeId: widget.showtime.id,
        userId: user.uid,
        selectedSeats: seats,
        bookingData: booking,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tickets booked. See you at the screen.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showtime = widget.showtime;
    final total = _selectedSeats.length * showtime.price;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(showtime.movieTitle, style: const TextStyle(fontSize: 16)),
            Text(
              '${showtime.cinemaName} · ${AppFormat.time(showtime.dateTime)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: FutureBuilder<HallModel?>(
        future: CinemaService().getHallById(showtime.hallId),
        builder: (context, hallSnapshot) {
          if (hallSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final hall = hallSnapshot.data;
          if (hall == null) {
            return const Center(child: Text('This hall could not be found'));
          }

          return Column(
            children: [
              const SizedBox(height: 8),
              const SeatLegend(),
              Expanded(
                child: StreamBuilder<List<String>>(
                  stream: _service.watchBookedSeats(showtime.id),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }
                    final booked = snapshot.data ?? showtime.bookedSeats;
                    return SeatMap(
                      hall: hall,
                      booked: booked.toSet(),
                      selected: _selectedSeats,
                      onToggle: (seatId) => _toggleSeat(seatId, booked),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.outline)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _selectedSeats.isEmpty
                                  ? 'Select your seats'
                                  : (_selectedSeats.toList()..sort()).join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              _selectedSeats.isEmpty
                                  ? AppFormat.money(showtime.price)
                                  : '${_selectedSeats.length} seats · ${AppFormat.money(total)}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: _selectedSeats.isEmpty || _saving
                            ? null
                            : _confirmBooking,
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Book'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
