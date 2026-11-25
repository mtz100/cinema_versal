import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/movie_model.dart';
import '../../../services/movie_service.dart';

class MovieFormScreen extends StatefulWidget {
  final MovieModel? movie; // null = add, not null = edit

  const MovieFormScreen({super.key, this.movie});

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
  final _service = MovieService();

  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _duration;
  late final TextEditingController _rating;
  late final TextEditingController _price;
  late final TextEditingController _posterUrl;
  late String _genre;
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
    _genre = _genres.contains(m?.genre) ? m!.genre : _genres.first;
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
        isFeatured: _isFeatured,
        isPopular: _isPopular,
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

  Widget _posterPreview() {
    final url = _posterUrl.text.trim();
    Widget child;
    if (url.startsWith('http')) {
      child = CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, __) =>
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        errorWidget: (_, __, ___) => const Center(
          child: Icon(
            Icons.broken_image_outlined,
            size: 40,
            color: AppColors.textSecondary,
          ),
        ),
      );
    } else {
      child = const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 40, color: AppColors.textSecondary),
          SizedBox(height: 8),
          Text(
            'Poster preview',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      );
    }

    return Container(
      height: 220,
      width: 150,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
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
                _posterPreview(),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _posterUrl,
                  keyboardType: TextInputType.url,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Poster image URL',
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
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('Featured'),
                  subtitle: const Text('Show in the Featured section'),
                  value: _isFeatured,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) => setState(() => _isFeatured = v),
                ),
                SwitchListTile(
                  title: const Text('Popular'),
                  subtitle: const Text('Show in the Popular section'),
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
