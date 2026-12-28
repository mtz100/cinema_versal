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
import '../../../services/payment_service.dart';
import '../payment/payment_screen.dart';

class SeatSelectionScreen extends StatefulWidget {
  final ShowtimeModel showtime;

  const SeatSelectionScreen({super.key, required this.showtime});

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  final Set<String> _selectedSeats = {};
  final BookingService _service = BookingService();
  late final Future<HallModel> _hallFuture;
  late final Stream<List<String>> _bookedSeatsStream;
  final bool _saving = false;

  @override
  void initState() {
    super.initState();
    _hallFuture = _loadHall();
    _bookedSeatsStream = _service.watchBookedSeats(widget.showtime.id);
  }

  Future<HallModel> _loadHall() async {
    final showtime = widget.showtime;
    try {
      if (showtime.hallId.trim().isNotEmpty) {
        final hall = await CinemaService().getHallById(showtime.hallId);
        if (hall != null) return hall;
      }
    } catch (_) {}
    // Fallback if hall document is missing or not found in DB:
    // Create a virtual hall matching showtime details so booking is never blocked!
    return HallModel(
      id: showtime.hallId.isNotEmpty ? showtime.hallId : 'standard-hall',
      cinemaId: showtime.cinemaId,
      name: showtime.hallName.isNotEmpty ? showtime.hallName : 'Main Hall',
      totalSeats: 60,
      rows: 6,
      seatsPerRow: 10,
    );
  }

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

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.confirmation_number_outlined, color: AppColors.gold),
            SizedBox(width: 10),
            Text('Confirm Tickets'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.showtime.movieTitle,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.showtime.cinemaName} · ${widget.showtime.hallName}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 2),
            Text(
              AppFormat.dateTime(widget.showtime.dateTime),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Selected Seats:'),
                Text(
                  seats.join(', '),
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Amount:'),
                Text(
                  AppFormat.money(total),
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Back'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              Navigator.pop(ctx, true);
            },
            child: const Text('Proceed to Payment'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // Create booking model for payment screen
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

    // Navigate to payment screen
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentScreen(
            booking: booking,
            selectedSeats: seats,
            totalPrice: total,
            bookingDateTime: widget.showtime.dateTime,
          ),
        ),
      );
    }
  }

  /// Shows a toast when booking fails due to seat already booked
  void _showBookingError(String error) {
    if (error.contains('was just booked') || error.contains('already booked')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: AppColors.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  error,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 4),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: AppColors.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(error),
              ),
            ],
          ),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  /// Shows a toast/message when user tries to book but seat is already taken
  void _showSeatAlreadyBooked(String seatId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Seat $seatId is already booked. Please select another seat.',
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 4),
      ),
    );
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
            Text(
              showtime.movieTitle,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              '${showtime.cinemaName} · ${showtime.hallName} · ${AppFormat.time(showtime.dateTime)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: FutureBuilder<HallModel>(
        future: _hallFuture,
        builder: (context, hallSnapshot) {
          if (hallSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.gold),
                  SizedBox(height: 12),
                  Text(
                    'Loading theater layout...',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          }
          final hall =
              hallSnapshot.data ??
              HallModel(
                cinemaId: showtime.cinemaId,
                name: showtime.hallName,
                totalSeats: 60,
                rows: 6,
                seatsPerRow: 10,
              );

          return Column(
            children: [
              const SizedBox(height: 8),
              const SeatLegend(),
              Expanded(
                child: StreamBuilder<List<String>>(
                  stream: _bookedSeatsStream,
                  builder: (context, snapshot) {
                    final booked =
                        (snapshot.hasData ? snapshot.data : null) ??
                        showtime.bookedSeats;
                    return SeatMap(
                      hall: hall,
                      booked: booked.toSet(),
                      selected: _selectedSeats,
                      onToggle: (seatId) => _toggleSeat(seatId, booked),
                    );
                  },
                ),
              ),

              // Bottom Booking Summary Card
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  border: const Border(
                    top: BorderSide(color: AppColors.outline),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, -4),
                    ),
                  ],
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
                                  : 'Seats: ${(_selectedSeats.toList()..sort()).join(", ")}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _selectedSeats.isEmpty
                                  ? '${AppFormat.money(showtime.price)} / seat'
                                  : '${_selectedSeats.length} seats · Total: ${AppFormat.money(total)}',
                              style: const TextStyle(
                                color: AppColors.gold,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(100, 48),
                          backgroundColor: _selectedSeats.isEmpty
                              ? AppColors.surfaceHigh
                              : AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: _selectedSeats.isEmpty ? 0 : 6,
                        ),
                        onPressed: _selectedSeats.isEmpty || _saving
                            ? null
                            : _confirmBooking,
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Book Seats',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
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
