import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/cinema_model.dart';
import '../../../services/cinema_service.dart';
import 'cinema_halls_screen.dart';

class AdminCinemasScreen extends StatelessWidget {
  const AdminCinemasScreen({super.key});

  void _showAddCinemaDialog(BuildContext context, CinemaService service) {
    final nameCtrl = TextEditingController();
    final cityCtrl = TextEditingController();
    final areaCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Cinema'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cityCtrl,
              decoration: const InputDecoration(labelText: 'City :'),
            ),
            TextField(
              controller: areaCtrl,
              decoration: const InputDecoration(labelText: 'Area:'),
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Cinema Name'),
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
              if (nameCtrl.text.isEmpty || cityCtrl.text.isEmpty) return;
              await service.addCinema(
                CinemaModel(
                  name: nameCtrl.text.trim(),
                  area: areaCtrl.text.trim(),
                  city: cityCtrl.text.trim(),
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showAddCinemaDialog(context, service),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<CinemaModel>>(
        stream: service.watchCinemas(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final cinemas = snapshot.data!;
          if (cinemas.isEmpty)
            return const Center(child: Text('No cinemas yet.'));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: cinemas.length,
            itemBuilder: (context, i) {
              final c = cinemas[i];
              return Card(
                color: AppColors.surface,
                child: ListTile(
                  leading: const Icon(
                    Icons.location_city,
                    color: AppColors.primary,
                  ),
                  title: Text('${c.name} (${c.city})'),
                  subtitle: Text(c.area),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CinemaHallsScreen(cinema: c),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
