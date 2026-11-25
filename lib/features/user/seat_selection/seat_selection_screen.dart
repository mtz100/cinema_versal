import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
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

  void _toggleSeat(String seatId, List<String> bookedSeats) {
    if (bookedSeats.contains(seatId)) return;
    setState(() {
      if (_selectedSeats.contains(seatId)) {
        _selectedSeats.remove(seatId);
      } else {
        _selectedSeats.add(seatId);
      }
    });
  }

  Future<void> _confirmBooking(HallModel hall) async {
    if (_selectedSeats.isEmpty) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    try {
      final booking = BookingModel(
        userId: user.uid,
        showtimeId: widget.showtime.id,
        movieTitle: widget.showtime.movieTitle,
        cinemaName: widget.showtime.cinemaName,
        hallName: widget.showtime.hallName,
        showtimeDateTime: widget.showtime.dateTime,
        seats: _selectedSeats.toList(),
        totalPrice: _selectedSeats.length * widget.showtime.price,
        createdAt: DateTime.now(),
      );

      await _service.bookSeats(
        showtimeId: widget.showtime.id,
        userId: user.uid,
        selectedSeats: _selectedSeats.toList(),
        bookingData: booking,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking successful!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Booking failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.showtime.movieTitle)),
      body: FutureBuilder<HallModel?>(
        future: CinemaService().getHallById(widget.showtime.hallId),
        builder: (context, hallSnapshot) {
          if (!hallSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final hall = hallSnapshot.data;
          if (hall == null) {
            return const Center(child: Text('Hall not found'));
          }

          return Column(
            children: [
              // شاشة السينما
              Container(
                height: 40,
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(100),
                  ),
                ),
                child: const Center(
                  child: Text(
                    'SCREEN',
                    style: TextStyle(color: Colors.white, letterSpacing: 4),
                  ),
                ),
              ),

              // المقاعد
              Expanded(
                child: StreamBuilder<List<String>>(
                  stream: _service.watchBookedSeats(widget.showtime.id),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }
                    final bookedSeats = snapshot.data ?? [];

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: hall.rows,
                      itemBuilder: (context, rowIndex) {
                        // تحويل رقم الصف لحرف (0 = A, 1 = B, ...)
                        final rowLetter = String.fromCharCode(65 + rowIndex);
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(hall.seatsPerRow, (colIndex) {
                            final seatId = '$rowLetter${colIndex + 1}';
                            final isBooked = bookedSeats.contains(seatId);
                            final isSelected = _selectedSeats.contains(seatId);

                            return GestureDetector(
                              onTap: () => _toggleSeat(seatId, bookedSeats),
                              child: Container(
                                margin: const EdgeInsets.all(2),
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: isBooked
                                      ? Colors.grey
                                      : isSelected
                                      ? AppColors.primary
                                      : Colors.white24,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Center(
                                  child: Text(
                                    seatId,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: isBooked
                                          ? Colors.black54
                                          : Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    );
                  },
                ),
              ),

              // شريط الحجز
              Container(
                padding: const EdgeInsets.all(16),
                color: AppColors.surface,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${_selectedSeats.length} seats • ${(_selectedSeats.length * widget.showtime.price).toStringAsFixed(0)} EGP',
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _selectedSeats.isEmpty
                            ? null
                            : () => _confirmBooking(hall),
                        child: const Text('Confirm Booking'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
