import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  static const _quotes = [
    'Your files are safer here than buried in your camera roll.',
    '256-bit encryption — because even your grocery list deserves respect.',
    'The cloud never loses things. Unlike your keys.',
    'Your data has more protection here than most bank vaults. You\'re welcome.',
    'Uploading files so you never have to email yourself again.',
    'If a hacker broke in and found only your work docs, that\'s punishment enough.',
    'Your files: encrypted, compressed, and better organized than your desk.',
    'Privacy is like a closed bathroom door — obvious why you want it.',
    'Saving your files so future-you can panic about fewer things.',
    'Our security is so strong, even we find it slightly intimidating.',
  ];

  late int _quoteIndex;
  double _opacity = 1.0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _quoteIndex = Random().nextInt(_quotes.length);
    _timer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      setState(() => _opacity = 0.0);
      Future.delayed(const Duration(milliseconds: 380), () {
        if (!mounted) return;
        setState(() {
          _quoteIndex = (_quoteIndex + 1) % _quotes.length;
          _opacity = 1.0;
        });
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 72,
                color: Color(0xFF4F6AF5),
              ),
              const SizedBox(height: 16),
              Text(
                'DigiLocker',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 52),
              AnimatedOpacity(
                opacity: _opacity,
                duration: const Duration(milliseconds: 380),
                child: Text(
                  _quotes[_quoteIndex],
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey,
                        height: 1.5,
                      ),
                ),
              ),
              const SizedBox(height: 40),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(Color(0xFF4F6AF5)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
