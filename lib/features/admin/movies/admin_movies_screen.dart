import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/movie_model.dart';
import '../../../services/movie_service.dart';
import 'movie_form_screen.dart';

class AdminMoviesScreen extends StatefulWidget {
  const AdminMoviesScreen({super.key});

  @override
  State<AdminMoviesScreen> createState() => _AdminMoviesScreenState();
}

class _AdminMoviesScreenState extends State<AdminMoviesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MovieService service,
    MovieModel movie,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Movie?'),
        content: Text(
          'Permanently delete "${movie.title}"? This cannot be undone.',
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

    try {
      await service.deleteMovie(movie);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Movie deleted successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete the movie'),
            backgroundColor: AppColors.error,
          ),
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.gold,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Movie',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        onPressed: () => _openForm(context),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search movies in catalog...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<MovieModel>>(
              stream: service.watchMovies(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.error_outline,
                    title: 'Failed to load movies',
                    message: '${snapshot.error}',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                var movies = snapshot.data!;
                final q = _searchCtrl.text.trim().toLowerCase();
                if (q.isNotEmpty) {
                  movies = movies
                      .where(
                        (m) =>
                            m.title.toLowerCase().contains(q) ||
                            m.genre.toLowerCase().contains(q),
                      )
                      .toList();
                }

                if (movies.isEmpty) {
                  return const EmptyState(
                    icon: Icons.movie_filter_outlined,
                    title: 'No movies in catalog',
                    message: 'Tap "+ Add Movie" to create your first title.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: movies.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final m = movies[i];
                    return Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.outline),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          onTap: () => _openForm(context, m),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 88,
                                height: 120,
                                child: CachedNetworkImage(
                                  imageUrl: m.posterUrl,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 300,
                                  maxWidthDiskCache: 600,
                                  errorWidget: (context, url, error) =>
                                      Container(
                                    color: AppColors.surfaceHigh,
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${m.genre} · ${m.duration} min',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        AppFormat.money(m.price),
                                        style: const TextStyle(
                                          color: AppColors.gold,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.gold.withValues(
                                                alpha: 0.15,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.star,
                                                  size: 11,
                                                  color: AppColors.gold,
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  m.rating.toStringAsFixed(1),
                                                  style: const TextStyle(
                                                    color: AppColors.gold,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          _badge(
                                            m.isComingSoon
                                                ? 'COMING SOON'
                                                : 'NOW SHOWING',
                                            m.isComingSoon
                                                ? AppColors.gold
                                                : AppColors.success,
                                          ),
                                          if (m.isFeatured)
                                            _badge(
                                              'HOME CARD',
                                              AppColors.primary,
                                            ),
                                          if (m.isPopular)
                                            _badge('POPULAR', AppColors.gold),
                                          if (m.hasCover)
                                            _badge(
                                              'COVER',
                                              AppColors.goldLight,
                                            ),
                                          if (m.hasTrailer)
                                            _badge(
                                              'TRAILER',
                                              AppColors.success,
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert),
                                onSelected: (v) {
                                  if (v == 'edit') _openForm(context, m);
                                  if (v == 'delete') {
                                    _confirmDelete(context, service, m);
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit, size: 16),
                                        SizedBox(width: 8),
                                        Text('Edit'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.delete,
                                          size: 16,
                                          color: AppColors.error,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Delete',
                                          style: TextStyle(
                                            color: AppColors.error,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
