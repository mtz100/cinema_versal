import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/trailer_launcher.dart';
import '../../../core/widgets/poster_image.dart';
import '../../../models/movie_model.dart';
import '../../../models/showtime_model.dart';
import '../../../services/showtime_service.dart';
import '../seat_selection/seat_selection_screen.dart';

class MovieDetailsScreen extends StatelessWidget {
  final MovieModel movie;
  final ShowtimeService? showtimeService;

  const MovieDetailsScreen({
    super.key,
    required this.movie,
    this.showtimeService,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Parallax Header with Poster & Blur Fade
          SliverAppBar(
            expandedHeight: 440,
            pinned: true,
            backgroundColor: AppColors.background,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              if (movie.hasTrailer)
                Padding(
                  padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
                  child: Material(
                    color: Colors.black54,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: AppColors.gold.withValues(alpha: 0.55),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => TrailerLauncher.open(
                        context,
                        movie.trailerUrl,
                        title: movie.title,
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.play_arrow_rounded,
                              color: AppColors.gold,
                              size: 18,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Trailer',
                              style: TextStyle(
                                color: AppColors.gold,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                movie.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.3,
                  fontSize: 18,
                  shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PosterImage(url: movie.displayCoverUrl),
                  // Multi-stop Gradient Fade
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.45, 0.85, 1.0],
                        colors: [
                          Color(0x55000000),
                          Color(0x33000000),
                          Color(0xDC07060B),
                          AppColors.background,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Movie Details Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tags Row
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _DetailBadge(
                        icon: Icons.star_rounded,
                        label: '${movie.rating.toStringAsFixed(1)} / 10',
                        isGold: true,
                      ),
                      _DetailBadge(
                        icon: Icons.schedule,
                        label: '${movie.duration} min',
                      ),
                      _DetailBadge(
                        icon: Icons.local_movies_outlined,
                        label: movie.genre,
                      ),
                      _DetailBadge(
                        icon: Icons.confirmation_number_outlined,
                        label: AppFormat.money(movie.price),
                      ),
                      if (movie.isComingSoon)
                        const _DetailBadge(
                          icon: Icons.upcoming_rounded,
                          label: 'Coming Soon',
                          isGold: true,
                        ),
                    ],
                  ),
                  if (movie.hasTrailer) ...[
                    const SizedBox(height: 18),
                    _WatchTrailerButton(
                      onPressed: () => TrailerLauncher.open(
                        context,
                        movie.trailerUrl,
                        title: movie.title,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),

                  // Synopsis Header
                  const Text(
                    'Synopsis',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: Text(
                      movie.description.isEmpty
                          ? 'In an unforgettable cinematic journey, follow the captivating narrative on the big screen.'
                          : movie.description,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.55,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Showtimes Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Available Showtimes',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'SELECT SEATS',
                          style: TextStyle(
                            color: AppColors.gold,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  StreamBuilder<List<ShowtimeModel>>(
                    stream: (showtimeService ?? ShowtimeService())
                        .watchShowtimesForMovie(
                      movie.id,
                      movieTitle: movie.title,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Could not load showtimes: ${snapshot.error}',
                            style: const TextStyle(color: AppColors.error),
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final showtimes = snapshot.data!;
                      if (showtimes.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.outline),
                          ),
                          child: const Column(
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                color: AppColors.textSecondary,
                                size: 28,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'No upcoming showtimes scheduled for this movie',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return Column(
                        children: [
                          for (final showtime in showtimes)
                            _ShowtimeCard(showtime: showtime),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isGold;

  const _DetailBadge({
    required this.icon,
    required this.label,
    this.isGold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isGold
            ? AppColors.gold.withValues(alpha: 0.16)
            : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isGold
              ? AppColors.gold.withValues(alpha: 0.5)
              : AppColors.outline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: isGold ? AppColors.gold : Colors.white70),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isGold ? AppColors.gold : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShowtimeCard extends StatelessWidget {
  final ShowtimeModel showtime;

  const _ShowtimeCard({required this.showtime});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Time badge
          Container(
            width: 76,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.gold.withValues(alpha: 0.2),
                  AppColors.gold.withValues(alpha: 0.08),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Text(
                  AppFormat.time(showtime.dateTime).split(' ').first,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                Text(
                  AppFormat.time(showtime.dateTime).split(' ').last,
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

          // Cinema and Hall info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showtime.cinemaName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${showtime.hallName} · ${AppFormat.day(showtime.dateTime)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppFormat.money(showtime.price),
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),

          // Select seats button
          SizedBox(
            width: 100,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 48),
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SeatSelectionScreen(showtime: showtime),
                  ),
                );
              },
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.event_seat, size: 16),
                  SizedBox(width: 6),
                  Text('Select', style: TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WatchTrailerButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _WatchTrailerButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [
            AppColors.gold.withValues(alpha: 0.22),
            AppColors.goldDeep.withValues(alpha: 0.14),
          ],
        ),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.55)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: const SizedBox(
            height: 50,
            width: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.play_circle_filled_rounded,
                  color: AppColors.gold,
                  size: 22,
                ),
                SizedBox(width: 8),
                Text(
                  'Watch Official Trailer',
                  style: TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
