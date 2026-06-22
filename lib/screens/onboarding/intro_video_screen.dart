import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class IntroVideoScreen extends StatefulWidget {
  /// Called when the video ends naturally or the user taps Skip.
  final VoidCallback onFinished;

  const IntroVideoScreen({super.key, required this.onFinished});

  @override
  State<IntroVideoScreen> createState() => _IntroVideoScreenState();
}

class _IntroVideoScreenState extends State<IntroVideoScreen> {
  late final VideoPlayerController _controller;
  bool _initialized = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset('assets/videos/intro.mp4')
      ..initialize().then((_) {
        if (!mounted) return;
        _controller.addListener(_checkCompletion);
        _controller.play();
        setState(() => _initialized = true);
      });
  }

  void _checkCompletion() {
    final val = _controller.value;
    if (!val.isInitialized) return;
    if (val.duration > Duration.zero && val.position >= val.duration) {
      _markDone();
    }
  }

  void _markDone() {
    if (_done) return;
    _done = true;
    debugPrint('[TIMING] _markDone called: ${DateTime.now().millisecondsSinceEpoch}ms epoch');
    _controller.removeListener(_checkCompletion);
    // Do NOT call _controller.pause() here — dispose() releases ExoPlayer
    // anyway, and the extra platform roundtrip adds latency before onFinished.
    debugPrint('[TIMING] calling onFinished: ${DateTime.now().millisecondsSinceEpoch}ms epoch');
    widget.onFinished();
  }

  @override
  void dispose() {
    debugPrint('[TIMING] IntroVideoScreen dispose() start: ${DateTime.now().millisecondsSinceEpoch}ms epoch');
    _controller.removeListener(_checkCompletion);
    _controller.dispose(); // releases ExoPlayer + texture asynchronously
    debugPrint('[TIMING] IntroVideoScreen dispose() end: ${DateTime.now().millisecondsSinceEpoch}ms epoch');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Video / loading indicator ──────────────────────────────────────────
          if (_initialized)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            )
          else
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),

          // ── Skip button ────────────────────────────────────────────────────────
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: TextButton(
                  onPressed: _markDone,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.black38,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: const Text('Skip'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
