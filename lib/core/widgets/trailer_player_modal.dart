import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../theme/app_colors.dart';
import '../utils/trailer_launcher.dart';

/// Floating in-app modal player supporting YouTube and direct video trailers
/// with play/pause and mute controls.
class TrailerPlayerModal extends StatelessWidget {
  final String title;
  final String trailerUrl;

  const TrailerPlayerModal({
    super.key,
    required this.title,
    required this.trailerUrl,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String trailerUrl,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close trailer',
      barrierColor: Colors.black.withValues(alpha: 0.84),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return Center(
          child: TrailerPlayerModal(title: title, trailerUrl: trailerUrl),
        );
      },
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }

  static bool get _supportsWebView =>
      (kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) &&
      WebViewPlatform.instance != null;

  @override
  Widget build(BuildContext context) {
    final youtubeId = TrailerLauncher.extractYoutubeId(trailerUrl);
    final isYoutube = youtubeId != null;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.45),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.24),
                    blurRadius: 32,
                    spreadRadius: 2,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ModalHeader(title: title, trailerUrl: trailerUrl),
                  if (isYoutube && _supportsWebView)
                    _YoutubeTrailerBody(
                      title: title,
                      videoId: youtubeId,
                      trailerUrl: trailerUrl,
                    )
                  else if (isYoutube && !_supportsWebView)
                    _WebViewUnavailableBody(trailerUrl: trailerUrl)
                  else
                    _DirectVideoTrailerBody(
                      title: title,
                      trailerUrl: trailerUrl,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModalHeader extends StatelessWidget {
  final String title;
  final String trailerUrl;

  const _ModalHeader({required this.title, required this.trailerUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF261922), AppColors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: AppColors.gold,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Text(
                  'OFFICIAL TRAILER',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.gold,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Open in browser',
            icon: const Icon(
              Icons.open_in_new_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            onPressed: () => TrailerLauncher.openExternal(context, trailerUrl),
          ),
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _YoutubeTrailerBody extends StatefulWidget {
  final String title;
  final String videoId;
  final String trailerUrl;

  const _YoutubeTrailerBody({
    required this.title,
    required this.videoId,
    required this.trailerUrl,
  });

  @override
  State<_YoutubeTrailerBody> createState() => _YoutubeTrailerBodyState();
}

class _YoutubeTrailerBodyState extends State<_YoutubeTrailerBody> {
  YoutubePlayerController? _controller;
  StreamSubscription<YoutubePlayerValue>? _valueSub;

  PlayerState _playerState = PlayerState.unknown;
  bool _isMuted = false;
  bool _useWebFallback = false;

  @override
  void initState() {
    super.initState();
    try {
      final controller = YoutubePlayerController(
        key: widget.videoId,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: false,
          playsInline: true,
          privacyEnhancedMode: true,
          origin: 'https://www.youtube-nocookie.com',
        ),
        onWebResourceError: (_) {
          if (mounted) setState(() => _useWebFallback = true);
        },
      );
      _controller = controller;
      controller.loadVideoById(videoId: widget.videoId);

      _valueSub = controller.stream.listen((value) {
        if (!mounted) return;
        if (value.hasError) {
          setState(() => _useWebFallback = true);
          return;
        }
        setState(() {
          _playerState = value.playerState;
        });
      });
    } catch (_) {
      _useWebFallback = true;
    }
  }

  @override
  void dispose() {
    _valueSub?.cancel();
    _controller?.close();
    super.dispose();
  }

  bool get _isPlaying =>
      _playerState == PlayerState.playing ||
      _playerState == PlayerState.buffering;

  Future<void> _togglePlay() async {
    final controller = _controller;
    if (controller == null) return;
    if (_isPlaying) {
      await controller.pauseVideo();
    } else {
      await controller.playVideo();
    }
  }

  Future<void> _toggleMute() async {
    final controller = _controller;
    if (controller == null) return;
    if (_isMuted) {
      await controller.unMute();
    } else {
      await controller.mute();
    }
    if (mounted) setState(() => _isMuted = !_isMuted);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_useWebFallback || controller == null) {
      return _YoutubeWebFallbackBody(
        videoId: widget.videoId,
        trailerUrl: widget.trailerUrl,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ColoredBox(
          color: Colors.black,
          child: YoutubePlayer(
            controller: controller,
            aspectRatio: 16 / 9,
            backgroundColor: Colors.black,
            enableFullScreenOnVerticalDrag: false,
            autoFullScreen: false,
          ),
        ),
        _PlayerControlsBar(
          isPlaying: _isPlaying,
          isMuted: _isMuted,
          onTogglePlay: _togglePlay,
          onToggleMute: _toggleMute,
        ),
      ],
    );
  }
}

/// Fallback player that loads YouTube's mobile watch page inside an in-app
/// WebView when iframe embedding is disabled by the video owner (101/150/152)
/// or blocked by YouTube embed configuration rules (153).
class _YoutubeWebFallbackBody extends StatefulWidget {
  final String videoId;
  final String trailerUrl;

  const _YoutubeWebFallbackBody({
    required this.videoId,
    required this.trailerUrl,
  });

  @override
  State<_YoutubeWebFallbackBody> createState() =>
      _YoutubeWebFallbackBodyState();
}

class _YoutubeWebFallbackBodyState extends State<_YoutubeWebFallbackBody> {
  late final WebViewController _webController;
  Timer? _pollTimer;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isPlaying = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _isLoading = false);
            _syncVideoState();
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() => _hasError = true);
            }
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            final scheme = uri.scheme.toLowerCase();
            // Prevent intent://, vnd.youtube://, or external app redirects
            if (scheme != 'http' && scheme != 'https') {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(
        Uri.parse('https://m.youtube.com/watch?v=${widget.videoId}'),
      );

    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 600),
      (_) => _syncVideoState(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _syncVideoState() async {
    if (!mounted) return;
    try {
      final raw = await _webController.runJavaScriptReturningResult(
        '''(() => {
          const v = document.querySelector('video');
          if (!v) return '';
          return JSON.stringify({
            paused: v.paused,
            muted: v.muted
          });
        })()''',
      );
      final text = raw.toString();
      if (text.isEmpty || text == '""' || text == 'null') return;
      // On Android, JS string results are often quoted JSON strings
      final cleaned = text.startsWith('"') && text.endsWith('"')
          ? text.substring(1, text.length - 1).replaceAll(r'\"', '"')
          : text;
      final parts = RegExp(
        r'"paused":(true|false),"muted":(true|false)',
      ).firstMatch(cleaned);
      if (parts == null || !mounted) return;
      final paused = parts.group(1) == 'true';
      final muted = parts.group(2) == 'true';
      setState(() {
        _isPlaying = !paused;
        _isMuted = muted;
      });
    } catch (_) {}
  }

  Future<void> _togglePlay() async {
    await _webController.runJavaScript(
      "const v=document.querySelector('video');if(v){v.paused?v.play():v.pause();}",
    );
    await _syncVideoState();
  }

  Future<void> _toggleMute() async {
    await _webController.runJavaScript(
      "const v=document.querySelector('video');if(v){v.muted=!v.muted;}",
    );
    await _syncVideoState();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return _PlayerErrorBody(trailerUrl: widget.trailerUrl);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              WebViewWidget(controller: _webController),
              if (_isLoading)
                const ColoredBox(
                  color: Colors.black87,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.gold),
                  ),
                ),
            ],
          ),
        ),
        _PlayerControlsBar(
          isPlaying: _isPlaying,
          isMuted: _isMuted,
          onTogglePlay: _togglePlay,
          onToggleMute: _toggleMute,
        ),
      ],
    );
  }
}

class _DirectVideoTrailerBody extends StatefulWidget {
  final String title;
  final String trailerUrl;

  const _DirectVideoTrailerBody({
    required this.title,
    required this.trailerUrl,
  });

  @override
  State<_DirectVideoTrailerBody> createState() =>
      _DirectVideoTrailerBodyState();
}

class _DirectVideoTrailerBodyState extends State<_DirectVideoTrailerBody> {
  late final VideoPlayerController _controller;
  bool _initialized = false;
  bool _hasError = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.trailerUrl),
    );
    _controller.addListener(_onPlayerUpdate);
    _init();
  }

  Future<void> _init() async {
    try {
      await _controller.initialize();
      if (!mounted) return;
      await _controller.play();
      if (mounted) {
        setState(() => _initialized = true);
      }
    } catch (_) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  void _onPlayerUpdate() {
    if (!mounted) return;
    if (_controller.value.hasError && !_hasError) {
      setState(() => _hasError = true);
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onPlayerUpdate);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_controller.value.isPlaying) {
      await _controller.pause();
    } else {
      await _controller.play();
    }
  }

  Future<void> _toggleMute() async {
    _isMuted = !_isMuted;
    await _controller.setVolume(_isMuted ? 0.0 : 1.0);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return _PlayerErrorBody(trailerUrl: widget.trailerUrl);
    }

    final val = _controller.value;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: val.isInitialized && val.aspectRatio > 0
              ? val.aspectRatio
              : 16 / 9,
          child: ColoredBox(
            color: Colors.black,
            child: !_initialized
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.gold),
                  )
                : GestureDetector(
                    onTap: _togglePlay,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        VideoPlayer(_controller),
                        if (!val.isPlaying)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.gold),
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: AppColors.gold,
                              size: 38,
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        _PlayerControlsBar(
          isPlaying: val.isPlaying,
          isMuted: _isMuted,
          onTogglePlay: _togglePlay,
          onToggleMute: _toggleMute,
        ),
      ],
    );
  }
}

class _PlayerControlsBar extends StatelessWidget {
  final bool isPlaying;
  final bool isMuted;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleMute;

  const _PlayerControlsBar({
    required this.isPlaying,
    required this.isMuted,
    required this.onTogglePlay,
    required this.onToggleMute,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      color: AppColors.surface,
      child: Row(
        children: [
          IconButton(
            tooltip: isMuted ? 'Unmute' : 'Mute',
            icon: Icon(
              isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: AppColors.textSecondary,
              size: 22,
            ),
            onPressed: onToggleMute,
          ),
          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: onTogglePlay,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.goldGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.gold.withValues(alpha: 0.35),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.black,
                    size: 30,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _PlayerErrorBody extends StatelessWidget {
  final String trailerUrl;

  const _PlayerErrorBody({required this.trailerUrl});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 44,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load trailer inside the app',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Check your internet connection or open the trailer externally.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.black,
            ),
            onPressed: () => TrailerLauncher.openExternal(context, trailerUrl),
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Open Externally'),
          ),
        ],
      ),
    );
  }
}

class _WebViewUnavailableBody extends StatelessWidget {
  final String trailerUrl;

  const _WebViewUnavailableBody({required this.trailerUrl});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.ondemand_video_rounded,
            color: AppColors.gold,
            size: 46,
          ),
          const SizedBox(height: 12),
          const Text(
            'Embedded player is unavailable right now',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'If you just updated the app, perform a full rebuild (flutter run) so native WebView support is active.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.black,
            ),
            onPressed: () => TrailerLauncher.openExternal(context, trailerUrl),
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Open Trailer in Browser'),
          ),
        ],
      ),
    );
  }
}
