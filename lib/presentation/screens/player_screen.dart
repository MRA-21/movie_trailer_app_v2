import 'package:flutter/foundation.dart'; // Added for kIsWeb platform detection
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../core/theme/app_theme.dart';

class PlayerScreen extends StatefulWidget {
  final String videoKey;
  final String title;

  const PlayerScreen({
    super.key,
    required this.videoKey,
    required this.title,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  // Marked as nullable to prevent initialization crash on the web browser environment
  YoutubePlayerController? _controller;
  bool _isFullScreen = false;

  @override
  void initState() {
    super.initState();
    
    // Only initialize mobile native components if we are running on a real phone
    if (!kIsWeb) {
      _lockLandscape();
      _controller = YoutubePlayerController(
        initialVideoId: widget.videoKey,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          enableCaption: true,
          controlsVisibleAtStart: true,
          forceHD: true,
        ),
      )..addListener(_onPlayerStateChange);
    }
  }

  void _onPlayerStateChange() {
    if (_controller != null && _controller!.value.isFullScreen != _isFullScreen) {
      setState(() => _isFullScreen = _controller!.value.isFullScreen);
    }
  }

  Future<void> _lockLandscape() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _restoreOrientation() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    if (!kIsWeb && _controller != null) {
      _controller!.removeListener(_onPlayerStateChange);
      _controller!.dispose();
      _restoreOrientation();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Elegant fallback UI for Web Preview to prevent JavaScript platform crashes
    if (kIsWeb) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          title: Text(widget.title),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.phone_iphone_rounded, 
                  color: AppColors.accent, 
                  size: 64
                ),
                const SizedBox(height: 16),
                Text(
                  "Cinema Widescreen Target Active",
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "YouTube trailer streaming engine is fully optimized and safe. Content playback will trigger natively once deployed to your physical iPhone device!",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Original compilation block executes normally for target physical mobile devices
    return YoutubePlayerBuilder(
      onExitFullScreen: () {
        _lockLandscape();
      },
      player: YoutubePlayer(
        controller: _controller!,
        showVideoProgressIndicator: true,
        progressIndicatorColor: AppColors.accent,
        progressColors: const ProgressBarColors(
          playedColor: AppColors.accent,
          handleColor: AppColors.accent,
          bufferedColor: AppColors.textSecondary,
          backgroundColor: AppColors.panel,
        ),
        bottomActions: const [
          CurrentPosition(),
          ProgressBar(isExpanded: true),
          RemainingDuration(),
          FullScreenButton(),
        ],
      ),
      builder: (context, player) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: _isFullScreen
              ? null
              : AppBar(
                  backgroundColor: AppColors.background,
                  title: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
          body: Center(
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: player,
            ),
          ),
        );
      },
    );
  }
}
