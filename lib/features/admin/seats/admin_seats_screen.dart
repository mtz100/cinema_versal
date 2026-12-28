import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/seat_map.dart';
import '../../../models/hall_model.dart';
import '../../../models/showtime_model.dart';
import '../../../services/booking_service.dart';
import '../../../services/cinema_service.dart';
import '../../../services/showtime_service.dart';

class AdminSeatsScreen extends StatelessWidget {
  const AdminSeatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ShowtimeModel>>(
      stream: ShowtimeService().watchShowtimes(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.error_outline,
            title: 'Seats unavailable',
            message: '${snapshot.error}',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final showtimes = snapshot.data!;
        if (showtimes.isEmpty) {
          return const EmptyState(
            icon: Icons.event_seat_outlined,
            title: 'No halls in play',
            message: 'Add a showtime and its seat map will appear here.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: showtimes.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final showtime = showtimes[index];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.event_seat, color: AppColors.gold),
                title: Text(showtime.movieTitle),
                subtitle: Text(
                  '${showtime.cinemaName} · ${showtime.hallName}\n'
                  '${AppFormat.dateTime(showtime.dateTime)}',
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _SeatBoardScreen(showtime: showtime),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _SeatBoardScreen extends StatelessWidget {
  final ShowtimeModel showtime;

  const _SeatBoardScreen({required this.showtime});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(showtime.hallName)),
      body: FutureBuilder<HallModel?>(
        future: CinemaService().getHallById(showtime.hallId),
        builder: (context, hallSnapshot) {
          if (hallSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final hall = hallSnapshot.data ??
              HallModel(
                cinemaId: showtime.cinemaId,
                name: showtime.hallName.isNotEmpty
                    ? showtime.hallName
                    : 'Main Hall',
                totalSeats: 60,
                rows: 6,
                seatsPerRow: 10,
              );
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                  '${showtime.movieTitle} · ${AppFormat.dateTime(showtime.dateTime)}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: 8),
              const SeatLegend(),
              Expanded(
                child: StreamBuilder<List<String>>(
                  stream: BookingService().watchBookedSeats(
                    showtime.id,
                    includeBookings: true,
                  ),
                  builder: (context, snapshot) {
                    final booked = (snapshot.data ?? showtime.bookedSeats)
                        .toSet();
                    final open = hall.rows * hall.seatsPerRow - booked.length;
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '$open open · ${booked.length} taken',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Expanded(
                          child: SeatMap(
                            hall: hall,
                            booked: booked,
                            selected: const {},
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
