import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class PosterImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  const PosterImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty || !cleanUrl.startsWith('http')) return _fallback();

    return CachedNetworkImage(
      imageUrl: cleanUrl,
      width: width,
      height: height,
      fit: fit,
      // Downscale image decoding to prevent memory spikes and UI thread freezes.
      memCacheWidth: 500,
      maxWidthDiskCache: 800,
      placeholder: (_, _) => _fallback(loading: true),
      errorWidget: (_, _, _) => _fallback(),
    );
  }

  Widget _fallback({bool loading = false}) {
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceHigh, AppColors.primaryDeep],
        ),
      ),
      child: Center(
        child: loading
            ? const CircularProgressIndicator(strokeWidth: 2)
            : const Icon(
                Icons.movie_creation_outlined,
                color: AppColors.gold,
                size: 36,
              ),
      ),
    );
  }
}
