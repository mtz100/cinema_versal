import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../services/admin_seed_service.dart';

Future<void> runEgyptDataSetupDialog(
  BuildContext context, {
  AdminSeedService? service,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.auto_awesome, color: AppColors.gold),
          SizedBox(width: 10),
          Expanded(child: Text('Setup Egypt Cinemas & Showtimes')),
        ],
      ),
      content: const Text(
        'This will add 6 Egyptian cinema branches (each with a 50-seat Hall 1) and schedule 3 showtimes (days 28, 29, 30) for every movie using each movie\'s exact price.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 44),
            backgroundColor: AppColors.gold,
            foregroundColor: Colors.black,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Add Data Now'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(
      child: CircularProgressIndicator(color: AppColors.gold),
    ),
  );

  try {
    final result = await (service ?? AdminSeedService())
        .seedEgyptCinemasAndShowtimes();
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Added ${result.cinemasAdded} cinemas, ${result.hallsAdded} halls (50 seats), '
          'and ${result.showtimesAdded} showtimes for ${result.moviesProcessed} movies.',
        ),
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 5),
      ),
    );
  } catch (e) {
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Setup failed: $e'),
        backgroundColor: AppColors.error,
      ),
    );
  }
}
