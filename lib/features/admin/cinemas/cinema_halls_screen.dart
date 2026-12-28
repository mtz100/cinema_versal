import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/cinema_model.dart';
import '../../../models/hall_model.dart';
import '../../../services/cinema_service.dart';

class CinemaHallsScreen extends StatelessWidget {
  final CinemaModel cinema;
  const CinemaHallsScreen({super.key, required this.cinema});

  void _showAddHallDialog(BuildContext context, CinemaService service) {
    final nameCtrl = TextEditingController();
    final seatsCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Hall to ${cinema.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Hall Name : '),
            ),
            TextField(
              controller: seatsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Total Seats : '),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final seats = int.tryParse(seatsCtrl.text.trim()) ?? 0;
              if (nameCtrl.text.isEmpty || seats <= 0) return;

              // تقسيم المقاعد: بنخلي عدد الأعمدة 10 ثابت، والصفوف بتتحسب
              final rows = (seats / 10).ceil();
              final seatsPerRow = (seats / rows).ceil();

              await service.addHall(
                HallModel(
                  cinemaId: cinema.id,
                  name: nameCtrl.text.trim(),
                  totalSeats: seats,
                  rows: rows,
                  seatsPerRow: seatsPerRow,
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = CinemaService();

    return Scaffold(
      appBar: AppBar(title: Text(cinema.name)),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showAddHallDialog(context, service),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<HallModel>>(
        stream: service.watchHalls(cinema.id),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final halls = snapshot.data!;
          if (halls.isEmpty) {
            return const Center(child: Text('No halls yet. Tap + to add one.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: halls.length,
            itemBuilder: (context, i) {
              final h = halls[i];
              return Card(
                color: AppColors.surface,
                child: ListTile(
                  leading: const Icon(
                    Icons.event_seat,
                    color: AppColors.primary,
                  ),
                  title: Text(h.name),
                  subtitle: Text('${h.totalSeats} seats • ${h.rows} rows'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: AppColors.error),
                    onPressed: () => service.deleteHall(h.id),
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
