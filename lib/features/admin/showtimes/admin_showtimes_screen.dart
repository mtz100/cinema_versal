import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/cinema_model.dart';
import '../../../models/hall_model.dart';
import '../../../models/movie_model.dart';
import '../../../models/showtime_model.dart';
import '../../../services/cinema_service.dart';
import '../../../services/movie_service.dart';
import '../../../services/showtime_service.dart';

class AdminShowtimesScreen extends StatelessWidget {
  const AdminShowtimesScreen({super.key});

  void _showAddShowtimeDialog(
    BuildContext context,
    ShowtimeService showtimeService,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        // بنخزن الـ IDs بدل الـ Objects عشان نتجنب مشكلة الـ Dropdown
        String? selectedMovieId;
        String? selectedCinemaId;
        String? selectedHallId;
        DateTime? selectedDateTime;
        final priceCtrl = TextEditingController();

        return StatefulBuilder(
          builder: (context, setState) {
            final movieService = MovieService();
            final cinemaService = CinemaService();

            return AlertDialog(
              title: const Text('Add Showtime'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1. اختيار الفيلم
                    StreamBuilder<List<MovieModel>>(
                      stream: movieService.watchAllMovies(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData)
                          return const CircularProgressIndicator();
                        final movies = snapshot.data!;
                        if (movies.isEmpty)
                          return const Text('No movies available');

                        // تأكد إن الـ ID المختار لسه موجود
                        if (selectedMovieId != null &&
                            !movies.any((m) => m.id == selectedMovieId)) {
                          selectedMovieId = null;
                        }

                        return DropdownButtonFormField<String>(
                          value: selectedMovieId, // بنستخدم الـ String ID
                          decoration: const InputDecoration(
                            labelText: 'Select Movie',
                          ),
                          items: movies
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m.id, // الـ value هو الـ ID
                                  child: Text(m.title),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => selectedMovieId = val),
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    // 2. اختيار السينما
                    StreamBuilder<List<CinemaModel>>(
                      stream: cinemaService.watchCinemas(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData)
                          return const CircularProgressIndicator();
                        final cinemas = snapshot.data!;
                        if (cinemas.isEmpty)
                          return const Text('No cinemas available');

                        if (selectedCinemaId != null &&
                            !cinemas.any((c) => c.id == selectedCinemaId)) {
                          selectedCinemaId = null;
                        }

                        return DropdownButtonFormField<String>(
                          value: selectedCinemaId,
                          decoration: const InputDecoration(
                            labelText: 'Select Cinema',
                          ),
                          items: cinemas
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text('${c.name} - ${c.city}'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              selectedCinemaId = val;
                              selectedHallId = null; // نصفر الصالة
                            });
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    // 3. اختيار الصالة
                    if (selectedCinemaId != null)
                      StreamBuilder<List<HallModel>>(
                        stream: cinemaService.watchHalls(selectedCinemaId!),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData)
                            return const CircularProgressIndicator();
                          final halls = snapshot.data!;
                          if (halls.isEmpty)
                            return const Text('No halls in this cinema');

                          if (selectedHallId != null &&
                              !halls.any((h) => h.id == selectedHallId)) {
                            selectedHallId = null;
                          }

                          return DropdownButtonFormField<String>(
                            value: selectedHallId,
                            decoration: const InputDecoration(
                              labelText: 'Select Hall',
                            ),
                            items: halls
                                .map(
                                  (h) => DropdownMenuItem(
                                    value: h.id,
                                    child: Text(h.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setState(() => selectedHallId = val),
                          );
                        },
                      ),
                    const SizedBox(height: 12),

                    // 4. التاريخ والوقت
                    ElevatedButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 30),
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
                      child: Text(
                        selectedDateTime == null
                            ? 'Pick Date & Time'
                            : '${selectedDateTime.toString().substring(0, 16)}',
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 5. السعر
                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Ticket Price (EGP)',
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
                TextButton(
                  onPressed: () async {
                    final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
                    if (selectedMovieId == null ||
                        selectedCinemaId == null ||
                        selectedHallId == null ||
                        selectedDateTime == null ||
                        price <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please fill all fields')),
                      );
                      return;
                    }

                    // عشان نحفظ، محتاجين نجيب الأسماء من الـ IDs
                    // (الحل ده بسيط، ممكن نجيبهم من الـ Streams، بس هنستخدم طريقة أسهل: نجيبهم من الداتابيز)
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

                    await showtimeService.addShowtime(
                      ShowtimeModel(
                        movieId: selectedMovieId!,
                        movieTitle: movieDoc.data()?['title'] ?? 'Unknown',
                        cinemaId: selectedCinemaId!,
                        cinemaName: cinemaDoc.data()?['name'] ?? 'Unknown',
                        hallId: selectedHallId!,
                        hallName: hallDoc.data()?['name'] ?? 'Unknown',
                        dateTime: selectedDateTime!,
                        price: price,
                      ),
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = ShowtimeService();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showAddShowtimeDialog(context, service),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<ShowtimeModel>>(
        stream: service.watchShowtimes(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final showtimes = snapshot.data!;
          if (showtimes.isEmpty)
            return const Center(child: Text('No showtimes yet. Tap + to add.'));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: showtimes.length,
            itemBuilder: (context, i) {
              final s = showtimes[i];
              return Card(
                color: AppColors.surface,
                child: ListTile(
                  title: Text(
                    s.movieTitle,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${s.cinemaName} - ${s.hallName}\n${s.dateTime.toString().substring(0, 16)}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: AppColors.error),
                    onPressed: () => service.deleteShowtime(s.id),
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
