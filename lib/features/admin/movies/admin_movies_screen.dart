import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/movie_model.dart';
import '../../../services/movie_service.dart';
import 'movie_form_screen.dart';

class AdminMoviesScreen extends StatelessWidget {
  const AdminMoviesScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    MovieService service,
    MovieModel movie,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete movie'),
        content: Text('Delete "${movie.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await service.deleteMovie(movie);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete the movie')),
        );
      }
    }
  }

  void _openForm(BuildContext context, [MovieModel? movie]) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MovieFormScreen(movie: movie)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = MovieService();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(context),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<MovieModel>>(
        stream: service.watchMovies(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Failed to load movies'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final movies = snapshot.data!;
          if (movies.isEmpty) {
            return const Center(
              child: Text(
                'No movies yet. Tap + to add one.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: movies.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final m = movies[i];
              return Card(
                color: AppColors.surface,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _openForm(context, m),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 80,
                        height: 110,
                        child: CachedNetworkImage(
                          imageUrl: m.posterUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) =>
                              const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${m.genre} • ${m.duration} min',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '⭐ ${m.rating}   •   ${m.price.toStringAsFixed(0)} EGP',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'edit') _openForm(context, m);
                          if (v == 'delete') {
                            _confirmDelete(context, service, m);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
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
