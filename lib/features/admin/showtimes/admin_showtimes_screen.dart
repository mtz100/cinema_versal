import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/cinema_model.dart';
import '../../../models/hall_model.dart';
import '../../../models/movie_model.dart';
import '../../../models/showtime_model.dart';
import '../../../services/cinema_service.dart';
import '../../../services/movie_service.dart';
import '../../../services/showtime_service.dart';
import '../widgets/egypt_seed_action.dart';

class AdminShowtimesScreen extends StatelessWidget {
  const AdminShowtimesScreen({super.key});

  void _showAddShowtimeDialog(
    BuildContext context,
    ShowtimeService showtimeService,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        String? selectedMovieId;
        String? selectedCinemaId;
        String? selectedHallId;
        DateTime? selectedDateTime;
        final priceCtrl = TextEditingController();
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setState) {
            final movieService = MovieService();
            final cinemaService = CinemaService();

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.schedule, color: AppColors.gold),
                  SizedBox(width: 10),
                  Text('Add Showtime'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1. Movie Selector
                    StreamBuilder<List<MovieModel>>(
                      stream: movieService.watchAllMovies(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const CircularProgressIndicator();
                        }
                        final movies = snapshot.data!;
                        if (movies.isEmpty) {
                          return const Text(
                            'No movies in catalog. Add one first.',
                          );
                        }

                        if (selectedMovieId != null &&
                            !movies.any((m) => m.id == selectedMovieId)) {
                          selectedMovieId = null;
                        }

                        return DropdownButtonFormField<String>(
                          initialValue: selectedMovieId,
                          decoration: const InputDecoration(
                            labelText: 'Select Movie',
                            prefixIcon: Icon(Icons.movie_filter_outlined),
                          ),
                          items: movies
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m.id,
                                  child: Text(
                                    m.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => selectedMovieId = val),
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    // 2. Cinema Selector
                    StreamBuilder<List<CinemaModel>>(
                      stream: cinemaService.watchCinemas(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const CircularProgressIndicator();
                        }
                        final cinemas = snapshot.data!;
                        if (cinemas.isEmpty) {
                          return const Text(
                            'No cinemas available. Add one first.',
                          );
                        }

                        if (selectedCinemaId != null &&
                            !cinemas.any((c) => c.id == selectedCinemaId)) {
                          selectedCinemaId = null;
                        }

                        return DropdownButtonFormField<String>(
                          key: ValueKey('cinema-$selectedCinemaId'),
                          initialValue: selectedCinemaId,
                          decoration: const InputDecoration(
                            labelText: 'Select Cinema Branch',
                            prefixIcon: Icon(Icons.location_city),
                          ),
                          items: cinemas
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text('${c.name} (${c.city})'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              selectedCinemaId = val;
                              selectedHallId = null;
                            });
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    // 3. Hall Selector
                    if (selectedCinemaId != null)
                      StreamBuilder<List<HallModel>>(
                        stream: cinemaService.watchHalls(selectedCinemaId!),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const CircularProgressIndicator();
                          }
                          final halls = snapshot.data!;
                          if (halls.isEmpty) {
                            return const Text(
                              'No halls in this cinema. Add one first.',
                            );
                          }

                          if (selectedHallId != null &&
                              !halls.any((h) => h.id == selectedHallId)) {
                            selectedHallId = null;
                          }

                          return DropdownButtonFormField<String>(
                            key: ValueKey(
                              'hall-$selectedCinemaId-$selectedHallId',
                            ),
                            initialValue: selectedHallId,
                            decoration: const InputDecoration(
                              labelText: 'Select Theater Hall',
                              prefixIcon: Icon(Icons.meeting_room_outlined),
                            ),
                            items: halls
                                .map(
                                  (h) => DropdownMenuItem(
                                    value: h.id,
                                    child: Text(
                                      '${h.name} (${h.totalSeats} seats)',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setState(() => selectedHallId = val),
                          );
                        },
                      ),
                    const SizedBox(height: 12),

                    // 4. Date & Time
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppColors.outline),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          Icons.calendar_today,
                          color: AppColors.gold,
                        ),
                        label: Text(
                          selectedDateTime == null
                              ? 'Pick Date & Time'
                              : AppFormat.dateTime(selectedDateTime!),
                          style: TextStyle(
                            color: selectedDateTime == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 60),
                            ),
                          );
                          if (date == null) return;
                          if (!context.mounted) return;
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.now(),
                          );
                          if (time == null) return;

                          setState(() {
                            selectedDateTime = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 5. Price
                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Ticket Price (EGP)',
                        prefixIcon: Icon(Icons.confirmation_number_outlined),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: AppColors.gold,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final price =
                              double.tryParse(priceCtrl.text.trim()) ?? 0;
                          if (selectedMovieId == null ||
                              selectedCinemaId == null ||
                              selectedHallId == null ||
                              selectedDateTime == null ||
                              selectedDateTime!.isBefore(
                                DateTime.now().subtract(
                                  const Duration(minutes: 10),
                                ),
                              ) ||
                              price <= 0 ||
                              !price.isFinite) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Fill all fields and choose a valid date and time',
                                ),
                              ),
                            );
                            return;
                          }

                          setState(() => saving = true);
                          try {
                            final movieDoc = await FirebaseFirestore.instance
                                .collection('movies')
                                .doc(selectedMovieId)
                                .get();
                            final cinemaDoc = await FirebaseFirestore.instance
                                .collection('cinemas')
                                .doc(selectedCinemaId)
                                .get();
                            final hallDoc = await FirebaseFirestore.instance
                                .collection('halls')
                                .doc(selectedHallId)
                                .get();
                            if (!movieDoc.exists ||
                                !cinemaDoc.exists ||
                                !hallDoc.exists) {
                              throw 'Movie, cinema or hall no longer exists';
                            }

                            await showtimeService.addShowtime(
                              ShowtimeModel(
                                movieId: selectedMovieId!,
                                movieTitle:
                                    movieDoc.data()?['title'] ?? 'Unknown',
                                cinemaId: selectedCinemaId!,
                                cinemaName:
                                    cinemaDoc.data()?['name'] ?? 'Unknown',
                                hallId: selectedHallId!,
                                hallName: hallDoc.data()?['name'] ?? 'Unknown',
                                dateTime: selectedDateTime!,
                                price: price,
                              ),
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Showtime saved successfully'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          } catch (error) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Could not save showtime: $error',
                                ),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          } finally {
                            if (context.mounted) {
                              setState(() => saving = false);
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Text('Save Showtime'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteShowtime(
    BuildContext context,
    ShowtimeService service,
    ShowtimeModel showtime,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Showtime?'),
        content: Text(
          'Delete showtime for "${showtime.movieTitle}" at ${showtime.cinemaName}?\n'
          '${AppFormat.dateTime(showtime.dateTime)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await service.deleteShowtime(showtime.id);
  }

  @override
  Widget build(BuildContext context) {
    final service = ShowtimeService();

    return Scaffold(
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'seed_egypt_showtimes',
            backgroundColor: AppColors.surfaceHigh,
            foregroundColor: AppColors.gold,
            icon: const Icon(Icons.auto_awesome),
            label: const Text(
              'Auto 3 Showtimes (28-30)',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            onPressed: () => runEgyptDataSetupDialog(context),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'add_showtime',
            backgroundColor: AppColors.gold,
            foregroundColor: Colors.black,
            icon: const Icon(Icons.add),
            label: const Text(
              'Add Showtime',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            onPressed: () => _showAddShowtimeDialog(context, service),
          ),
        ],
      ),
      body: StreamBuilder<List<ShowtimeModel>>(
        stream: service.watchShowtimes(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.error_outline,
              title: 'Showtimes unavailable',
              message: '${snapshot.error}',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final showtimes = snapshot.data!;
          if (showtimes.isEmpty) {
            return const EmptyState(
              icon: Icons.schedule_outlined,
              title: 'No showtimes scheduled',
              message:
                  'Tap "+ Add Showtime" to schedule dates and ticket prices.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 152),
            itemCount: showtimes.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final s = showtimes[i];
              return Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 70,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              AppFormat.time(s.dateTime).split(' ').first,
                              style: const TextStyle(
                                color: AppColors.gold,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              AppFormat.time(s.dateTime).split(' ').last,
                              style: const TextStyle(
                                color: AppColors.gold,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.movieTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${s.cinemaName} · ${s.hallName}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${AppFormat.day(s.dateTime)} · ${AppFormat.money(s.price)}',
                              style: const TextStyle(
                                color: AppColors.gold,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                        ),
                        onPressed: () =>
                            _confirmDeleteShowtime(context, service, s),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
