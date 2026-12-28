import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/trailer_launcher.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/movie_model.dart';
import '../../../services/movie_service.dart';

class MovieFormScreen extends StatefulWidget {
  final MovieModel? movie; // null = add, not null = edit
  final MovieService? movieService;

  const MovieFormScreen({super.key, this.movie, this.movieService});

  @override
  State<MovieFormScreen> createState() => _MovieFormScreenState();
}

class _MovieFormScreenState extends State<MovieFormScreen> {
  static const _genres = [
    'Action',
    'Comedy',
    'Drama',
    'Horror',
    'Sci-Fi',
    'Romance',
    'Animation',
    'Thriller',
  ];

  final _formKey = GlobalKey<FormState>();
  late final MovieService _service = widget.movieService ?? MovieService();

  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _duration;
  late final TextEditingController _rating;
  late final TextEditingController _price;
  late final TextEditingController _posterUrl;
  late final TextEditingController _coverUrl;
  late final TextEditingController _trailerUrl;
  late String _genre;
  late String _releaseStatus;
  late bool _isFeatured;
  late bool _isPopular;

  bool _saving = false;

  bool get _isEdit => widget.movie != null;

  @override
  void initState() {
    super.initState();
    final m = widget.movie;
    _title = TextEditingController(text: m?.title ?? '');
    _description = TextEditingController(text: m?.description ?? '');
    _duration = TextEditingController(text: m == null ? '' : '${m.duration}');
    _rating = TextEditingController(text: m == null ? '' : '${m.rating}');
    _price = TextEditingController(text: m == null ? '' : '${m.price}');
    _posterUrl = TextEditingController(text: m?.posterUrl ?? '');
    _coverUrl = TextEditingController(text: m?.coverUrl ?? '');
    _trailerUrl = TextEditingController(text: m?.trailerUrl ?? '');
    _genre = _genres.contains(m?.genre) ? m!.genre : _genres.first;
    _releaseStatus = m?.releaseStatus ?? MovieModel.statusNowShowing;
    _isFeatured = m?.isFeatured ?? false;
    _isPopular = m?.isPopular ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _duration.dispose();
    _rating.dispose();
    _price.dispose();
    _posterUrl.dispose();
    _coverUrl.dispose();
    _trailerUrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final movie = MovieModel(
        id: widget.movie?.id ?? '',
        title: _title.text.trim(),
        description: _description.text.trim(),
        genre: _genre,
        duration: int.parse(_duration.text.trim()),
        rating: double.parse(_rating.text.trim()),
        price: double.parse(_price.text.trim()),
        posterUrl: _posterUrl.text.trim(),
        coverUrl: _coverUrl.text.trim(),
        trailerUrl: _trailerUrl.text.trim(),
        releaseStatus: _releaseStatus,
        isFeatured: _isFeatured,
        isPopular: _isPopular,
        createdAt: widget.movie?.createdAt,
      );

      if (_isEdit) {
        await _service.updateMovie(movie);
      } else {
        await _service.addMovie(movie);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('Save movie error: $e');
      _showMessage('Failed to save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Widget _imagePreview({
    required String url,
    required double width,
    required double height,
    required String placeholderLabel,
    required IconData placeholderIcon,
  }) {
    Widget child;
    if (url.startsWith('http')) {
      child = CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        memCacheWidth: 720,
        maxWidthDiskCache: 1080,
        placeholder: (context, url) =>
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        errorWidget: (context, url, error) => const Center(
          child: Icon(
            Icons.broken_image_outlined,
            size: 36,
            color: AppColors.textSecondary,
          ),
        ),
      );
    } else {
      child = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(placeholderIcon, size: 32, color: AppColors.textSecondary),
          const SizedBox(height: 6),
          Text(
            placeholderLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      );
    }

    return Container(
      height: height,
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline),
      ),
      child: child,
    );
  }

  String? _positiveNumber(String? v, {bool integer = false, double? max}) {
    if (v == null || v.trim().isEmpty) return 'Required';
    final n = integer ? int.tryParse(v.trim()) : double.tryParse(v.trim());
    if (n == null) return 'Enter a valid number';
    if (n <= 0) return 'Must be greater than 0';
    if (max != null && n > max) return 'Must be at most ${max.toInt()}';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Movie' : 'Add Movie')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _imagePreview(
                      url: _posterUrl.text.trim(),
                      width: 118,
                      height: 170,
                      placeholderLabel: 'Poster\n(Outside)',
                      placeholderIcon: Icons.portrait_outlined,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _imagePreview(
                        url: _coverUrl.text.trim(),
                        width: double.infinity,
                        height: 130,
                        placeholderLabel: 'Cover\n(Booking Page)',
                        placeholderIcon: Icons.panorama_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                TextFormField(
                  controller: _posterUrl,
                  keyboardType: TextInputType.url,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Poster image URL',
                    hintText: 'Shown on movie cards (outside)',
                    prefixIcon: Icon(Icons.link),
                  ),
                  validator: (v) {
                    final url = v?.trim() ?? '';
                    if (url.isEmpty) return 'Poster URL is required';
                    if (!url.startsWith('http')) {
                      return 'Enter a valid link starting with http';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _coverUrl,
                  keyboardType: TextInputType.url,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Cover image URL (optional)',
                    hintText: 'Shown inside booking details page',
                    prefixIcon: Icon(Icons.panorama_outlined),
                  ),
                  validator: (v) {
                    final url = v?.trim() ?? '';
                    if (url.isEmpty) return null;
                    if (TrailerLauncher.parseHttpUri(url) == null) {
                      return 'Enter a valid http/https cover link';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _trailerUrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Trailer URL (optional)',
                    hintText: 'https://youtube.com/watch?v=...',
                    prefixIcon: Icon(Icons.play_circle_outline),
                  ),
                  validator: (v) {
                    final url = v?.trim() ?? '';
                    if (url.isEmpty) return null;
                    if (TrailerLauncher.parseHttpUri(url) == null) {
                      return 'Enter a valid http/https trailer link';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _title,
                  label: 'Title',
                  icon: Icons.movie_outlined,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Title is required'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _description,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Description is required'
                      : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _genre,
                  decoration: const InputDecoration(labelText: 'Genre'),
                  items: _genres
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) => setState(() => _genre = v ?? _genre),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _duration,
                  label: 'Duration (minutes)',
                  icon: Icons.timer_outlined,
                  keyboardType: TextInputType.number,
                  validator: (v) => _positiveNumber(v, integer: true),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _rating,
                  label: 'Rating (0 - 10)',
                  icon: Icons.star_outline,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (v) => _positiveNumber(v, max: 10),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _price,
                  label: 'Ticket price (EGP)',
                  icon: Icons.payments_outlined,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (v) => _positiveNumber(v),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Release Status',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _ReleaseStatusOption(
                        label: 'Now Showing',
                        icon: Icons.local_movies_rounded,
                        selected: _releaseStatus == MovieModel.statusNowShowing,
                        activeColor: AppColors.success,
                        onTap: () => setState(
                          () => _releaseStatus = MovieModel.statusNowShowing,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ReleaseStatusOption(
                        label: 'Coming Soon',
                        icon: Icons.upcoming_rounded,
                        selected: _releaseStatus == MovieModel.statusComingSoon,
                        activeColor: AppColors.gold,
                        onTap: () => setState(
                          () => _releaseStatus = MovieModel.statusComingSoon,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Show in Home Card (Featured)'),
                  subtitle: const Text(
                    'Display this movie in the Home Featured Premieres cards',
                  ),
                  value: _isFeatured,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) => setState(() => _isFeatured = v),
                ),
                SwitchListTile(
                  title: const Text('Popular'),
                  subtitle: const Text('Prioritize in Now Showing'),
                  value: _isPopular,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) => setState(() => _isPopular = v),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: _isEdit ? 'Save Changes' : 'Add Movie',
                  isLoading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReleaseStatusOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _ReleaseStatusOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: selected
                ? activeColor.withValues(alpha: 0.16)
                : AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? activeColor.withValues(alpha: 0.75)
                  : AppColors.outline,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? activeColor : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? activeColor : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
