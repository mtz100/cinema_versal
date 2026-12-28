import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/trailer_launcher.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/poster_image.dart';
import '../../../models/movie_model.dart';
import '../../../services/movie_service.dart';
import '../movie_details/movie_details_screen.dart';
import '../widgets/movie_card.dart';

class HomeScreen extends StatefulWidget {
  final MovieService? movieService;

  const HomeScreen({
    super.key,
    this.movieService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final MovieService _movieService = widget.movieService ?? MovieService();
  String _selectedGenre = 'All';

  final List<String> _genres = [
    'All',
    'Action',
    'Drama',
    'Sci-Fi',
    'Comedy',
    'Thriller',
    'Animation',
    'Horror',
  ];

  void _open(BuildContext context, MovieModel movie) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MovieDetailsScreen(movie: movie)),
    );
  }

  bool _matchesGenre(MovieModel movie) {
    if (_selectedGenre == 'All') return true;
    return movie.genre.toLowerCase().contains(_selectedGenre.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        // Top Cinema Versal Brand Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 18, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [
                          AppColors.textPrimary,
                          AppColors.goldLight,
                        ],
                      ).createShader(bounds),
                      child: const Text(
                        'CINEMA VERSAL',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'PREMIER CINEMA EXPERIENCE',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.gold.withValues(alpha: 0.78),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.4),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star, color: AppColors.gold, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'MEMBER',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w800,
                        fontSize: 10.5,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Stream for Movies
        StreamBuilder<List<MovieModel>>(
          stream: _movieService.watchAllMovies(),
          builder: (context, snapshot) {
            // While loading, show animated skeleton
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _featuredHeader(),
                  _featuredSkeleton(),
                  const SizedBox(height: 20),
                  _genreBar(),
                  const SizedBox(height: 20),
                  _popularSkeleton(),
                ],
              );
            }

            final allMovies = snapshot.data ?? [];

            final nowShowingAll =
                allMovies.where((m) => m.isNowShowing).toList();
            final comingSoonAll =
                allMovies.where((m) => m.isComingSoon).toList();

            // Only show movies explicitly enabled for the Home Featured Card by Admin
            final featured = allMovies.where((m) => m.isFeatured).toList();

            final filteredNowShowing =
                nowShowingAll.where(_matchesGenre).toList()
                  ..sort((a, b) {
                    if (a.isPopular == b.isPopular) return 0;
                    return a.isPopular ? -1 : 1;
                  });

            final filteredComingSoon =
                comingSoonAll.where(_matchesGenre).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Featured Carousel (shown when empty catalog or admin selected at least 1 featured movie)
                if (allMovies.isEmpty) ...[
                  _featuredHeader(),
                  SizedBox(
                    height: 380,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.outline),
                      ),
                      child: const EmptyState(
                        icon: Icons.movie_filter_outlined,
                        title: 'No Movies in Catalog Yet',
                        message: 'New movies are coming soon.',
                      ),
                    ),
                  ),
                ] else if (featured.isNotEmpty) ...[
                  _featuredHeader(),
                  _FeaturedCarousel(
                    movies: featured,
                    onOpenMovie: (movie) => _open(context, movie),
                  ),
                ],

                // Genre Pills
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: _genreBar(),
                ),

                // Now Showing Section Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Now Showing',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              color: AppColors.success,
                              size: 7,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'IN THEATERS',
                              style: TextStyle(
                                color: AppColors.success,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Now Showing Horizontal Reel
                SizedBox(
                  height: 290,
                  child: filteredNowShowing.isEmpty
                      ? const Center(
                          child: Text(
                            'No movies currently showing in this genre.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: filteredNowShowing.length,
                          itemBuilder: (context, i) {
                            final m = filteredNowShowing[i];
                            return MovieCard(
                              movie: m,
                              onTap: () => _open(context, m),
                            );
                          },
                        ),
                ),

                // Coming Soon Section Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Coming Soon',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.upcoming_rounded,
                              color: AppColors.gold,
                              size: 12,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'UPCOMING',
                              style: TextStyle(
                                color: AppColors.gold,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Coming Soon Vertical List (Stacked one below another)
                if (filteredComingSoon.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 22,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.outline),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.upcoming_outlined,
                            color: AppColors.gold,
                            size: 22,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No upcoming movies scheduled in this genre yet.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        for (final m in filteredComingSoon)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ComingSoonCard(
                              movie: m,
                              onTap: () => _open(context, m),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _featuredHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Featured Premieres',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
          Text(
            'SPOTLIGHT',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.gold.withValues(alpha: 0.8),
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _genreBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _genres.map((genre) {
          final isSelected = _selectedGenre == genre;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(genre),
              selected: isSelected,
              showCheckmark: false,
              labelStyle: TextStyle(
                color: isSelected ? Colors.black : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 13,
              ),
              selectedColor: AppColors.gold,
              backgroundColor: AppColors.surfaceHigh,
              side: BorderSide(
                color: isSelected ? AppColors.gold : AppColors.outline,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onSelected: (_) {
                setState(() => _selectedGenre = genre);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _featuredSkeleton() {
    return Container(
      height: 380,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.outline),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.gold, strokeWidth: 2.5),
            SizedBox(height: 14),
            Text(
              'Loading Cinema Versal...',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _popularSkeleton() {
    return SizedBox(
      height: 290,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: 3,
        itemBuilder: (context, index) => Container(
          width: 156,
          margin: const EdgeInsets.only(right: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outline),
          ),
        ),
      ),
    );
  }
}

class _FeaturedCarousel extends StatefulWidget {
  final List<MovieModel> movies;
  final ValueChanged<MovieModel> onOpenMovie;

  const _FeaturedCarousel({
    required this.movies,
    required this.onOpenMovie,
  });

  @override
  State<_FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<_FeaturedCarousel> {
  static const _autoSlideInterval = Duration(milliseconds: 4200);
  static const _slideDuration = Duration(milliseconds: 900);

  late final PageController _controller = PageController(
    viewportFraction: 0.85,
  );
  Timer? _autoSlideTimer;
  int _currentPage = 0;
  bool _userDragging = false;

  @override
  void initState() {
    super.initState();
    _restartAutoSlide();
  }

  @override
  void didUpdateWidget(covariant _FeaturedCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.movies.isNotEmpty && _currentPage >= widget.movies.length) {
      _currentPage = 0;
      if (_controller.hasClients) {
        _controller.jumpToPage(0);
      }
    }
    if (oldWidget.movies.length != widget.movies.length) {
      _restartAutoSlide();
    }
  }

  void _restartAutoSlide() {
    _autoSlideTimer?.cancel();
    if (widget.movies.length <= 1) return;
    _autoSlideTimer = Timer.periodic(_autoSlideInterval, (_) {
      if (!mounted || _userDragging || !_controller.hasClients) return;
      final nextPage = (_currentPage + 1) % widget.movies.length;
      _controller.animateToPage(
        nextPage,
        duration: _slideDuration,
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 384,
          child: Listener(
            onPointerDown: (_) => _userDragging = true,
            onPointerUp: (_) {
              _userDragging = false;
              _restartAutoSlide();
            },
            onPointerCancel: (_) {
              _userDragging = false;
              _restartAutoSlide();
            },
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.movies.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
              },
              itemBuilder: (context, index) {
                final movie = widget.movies[index];
                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final page = (_controller.hasClients &&
                            _controller.position.haveDimensions)
                        ? (_controller.page ?? _currentPage.toDouble())
                        : _currentPage.toDouble();
                    final delta = (page - index).clamp(-1.0, 1.0);
                    final distance = delta.abs();
                    final scale = lerpDouble(1.0, 0.90, distance)!;
                    final opacity = lerpDouble(1.0, 0.62, distance)!;
                    final verticalOffset = distance * 14.0;
                    final perspective = Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY(delta * 0.20);

                    return Transform.translate(
                      offset: Offset(0, verticalOffset),
                      child: Transform(
                        alignment: Alignment.center,
                        transform: perspective,
                        child: Transform.scale(
                          scale: scale,
                          child: Opacity(
                            opacity: opacity,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 8,
                              ),
                              child: _HeroBannerCard(
                                movie: movie,
                                parallaxDelta: delta,
                                onTap: () => widget.onOpenMovie(movie),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        if (widget.movies.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.movies.length, (index) {
              final active = index == _currentPage;
              return GestureDetector(
                onTap: () {
                  _controller.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeInOutCubic,
                  );
                  _restartAutoSlide();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 26 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: active
                        ? const LinearGradient(
                            colors: [AppColors.goldLight, AppColors.primary],
                          )
                        : null,
                    color: active ? null : AppColors.outline,
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.45),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _HeroBannerCard extends StatelessWidget {
  final MovieModel movie;
  final double parallaxDelta;
  final VoidCallback onTap;

  const _HeroBannerCard({
    required this.movie,
    this.parallaxDelta = 0.0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.22),
              blurRadius: 28,
              spreadRadius: 1,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Transform.scale(
                scale: 1.08,
                child: Transform.translate(
                  offset: Offset(parallaxDelta * -20, 0),
                  child: PosterImage(url: movie.posterUrl),
                ),
              ),
              // Gradient Shade
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x22000000),
                      Color(0x66000000),
                      Color(0xFE07060B),
                    ],
                    stops: [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              // Watch Trailer Pill (Top Right)
              if (movie.hasTrailer)
                Positioned(
                  top: 14,
                  right: 14,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.72),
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
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.play_circle_filled_rounded,
                              color: AppColors.gold,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Watch Trailer',
                              style: TextStyle(
                                color: AppColors.gold,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              // Content Info
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                size: 13,
                                color: Colors.black,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                movie.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            movie.genre,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${movie.duration}m',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      movie.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppFormat.money(movie.price),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.gold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFF5D68),
                                AppColors.primaryDeep,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.4),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.confirmation_number_outlined,
                                color: Colors.white,
                                size: 16,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Book Now',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _ComingSoonCard extends StatelessWidget {
  final MovieModel movie;
  final VoidCallback onTap;

  const _ComingSoonCard({required this.movie, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: AppColors.darkCardGradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.gold.withValues(alpha: 0.28),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 90,
                  height: 128,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PosterImage(url: movie.posterUrl),
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                size: 10,
                                color: AppColors.gold,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                movie.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Text(
                            'COMING SOON',
                            style: TextStyle(
                              color: AppColors.gold,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      movie.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${movie.genre} · ${movie.duration}m',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      movie.description.isEmpty
                          ? 'Premiere coming soon to Cinema Versal.'
                          : movie.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (movie.hasTrailer)
                          Material(
                            color: AppColors.surfaceHigh,
                            shape: StadiumBorder(
                              side: BorderSide(
                                color: AppColors.gold.withValues(alpha: 0.45),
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
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.play_arrow_rounded,
                                      size: 14,
                                      color: AppColors.gold,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Trailer',
                                      style: TextStyle(
                                        color: AppColors.gold,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        const Spacer(),
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Details',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: AppColors.gold,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
