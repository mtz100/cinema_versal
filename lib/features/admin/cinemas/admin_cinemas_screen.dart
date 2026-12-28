import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/cinema_model.dart';
import '../../../services/cinema_service.dart';
import '../widgets/egypt_seed_action.dart';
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
        title: const Row(
          children: [
            Icon(Icons.add_location_alt, color: AppColors.gold),
            SizedBox(width: 10),
            Text('Add Cinema Branch'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Cinema Name (e.g. Cinema Versal VIP)',
                prefixIcon: Icon(Icons.movie),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: cityCtrl,
              decoration: const InputDecoration(
                labelText: 'City (e.g. Cairo, Alexandria)',
                prefixIcon: Icon(Icons.location_city),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: areaCtrl,
              decoration: const InputDecoration(
                labelText: 'Area / Mall (e.g. New Cairo, Mall of Arabia)',
                prefixIcon: Icon(Icons.map_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.black,
            ),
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
            child: const Text('Save Cinema'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteCinema(
    BuildContext context,
    CinemaService service,
    CinemaModel cinema,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Cinema?'),
        content: Text(
          'Delete "${cinema.name}" (${cinema.city}) and its halls?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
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
    await service.deleteCinema(cinema.id);
  }

  @override
  Widget build(BuildContext context) {
    final service = CinemaService();

    return Scaffold(
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'seed_egypt_cinemas',
            backgroundColor: AppColors.surfaceHigh,
            foregroundColor: AppColors.gold,
            icon: const Icon(Icons.auto_awesome),
            label: const Text(
              'Setup 6 Egypt Cinemas',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            onPressed: () => runEgyptDataSetupDialog(context),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'add_cinema',
            backgroundColor: AppColors.gold,
            foregroundColor: Colors.black,
            icon: const Icon(Icons.add),
            label: const Text(
              'Add Cinema',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            onPressed: () => _showAddCinemaDialog(context, service),
          ),
        ],
      ),
      body: StreamBuilder<List<CinemaModel>>(
        stream: service.watchCinemas(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.error_outline,
              title: 'Cinemas unavailable',
              message: '${snapshot.error}',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final cinemas = snapshot.data!;
          if (cinemas.isEmpty) {
            return const EmptyState(
              icon: Icons.location_city_outlined,
              title: 'No cinemas listed',
              message:
                  'Tap "+ Add Cinema" to register your first theater branch.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 152),
            itemCount: cinemas.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final c = cinemas[i];
              return Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.outline),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.location_city,
                      color: AppColors.gold,
                      size: 24,
                    ),
                  ),
                  title: Text(
                    c.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    '${c.city} · ${c.area.isEmpty ? "General Area" : c.area}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                        ),
                        onPressed: () =>
                            _confirmDeleteCinema(context, service, c),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 14),
                    ],
                  ),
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
