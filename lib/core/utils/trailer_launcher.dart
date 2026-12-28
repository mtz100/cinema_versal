import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../theme/app_colors.dart';
import '../widgets/trailer_player_modal.dart';

/// Parses trailer URLs and launches the in-app floating trailer player.
class TrailerLauncher {
  /// Returns a validated HTTP/HTTPS [Uri], or null when [rawUrl] is invalid.
  static Uri? parseHttpUri(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasAuthority) return null;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return null;
    return uri;
  }

  /// Extracts an 11-character YouTube video ID from common YouTube URL formats.
  static String? extractYoutubeId(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final directMatch = YoutubePlayerController.convertUrlToId(trimmed);
    if (directMatch != null && directMatch.isNotEmpty) {
      return directMatch;
    }

    final uri = parseHttpUri(trimmed);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();

    String? candidate;
    if (host == 'youtu.be' || host.endsWith('.youtu.be')) {
      candidate = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    } else if (host.contains('youtube.com') ||
        host.contains('youtube-nocookie.com')) {
      if (uri.path == '/watch') {
        candidate = uri.queryParameters['v'];
      } else if (uri.pathSegments.length >= 2 &&
          const {'embed', 'shorts', 'live', 'v'}
              .contains(uri.pathSegments.first)) {
        candidate = uri.pathSegments[1];
      }
    }

    if (candidate != null &&
        RegExp(r'^[_\-a-zA-Z0-9]{11}$').hasMatch(candidate)) {
      return candidate;
    }
    return null;
  }

  /// Opens the trailer inside an in-app floating modal player.
  static Future<void> open(
    BuildContext context,
    String rawUrl, {
    String title = 'Official Trailer',
  }) async {
    final uri = parseHttpUri(rawUrl);
    if (uri == null) {
      _showError(context, 'Invalid trailer link');
      return;
    }
    await TrailerPlayerModal.show(
      context,
      title: title,
      trailerUrl: rawUrl.trim(),
    );
  }

  /// Fallback to launch the trailer URL in an external app or browser.
  static Future<void> openExternal(BuildContext context, String rawUrl) async {
    final uri = parseHttpUri(rawUrl);
    if (uri == null) {
      _showError(context, 'Invalid trailer link');
      return;
    }

    try {
      var launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!launched && context.mounted) {
        _showError(context, 'Could not open trailer link');
      }
    } catch (_) {
      if (context.mounted) {
        _showError(context, 'Could not open trailer link');
      }
    }
  }

  static void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
      ),
    );
  }
}
