import 'dart:async';
import 'package:flutter/material.dart';

class FrameStreamViewer extends StatefulWidget {
  final String serverUrl;
  final BoxFit fit;
  final ImageErrorWidgetBuilder? errorBuilder;

  const FrameStreamViewer({
    Key? key,
    required this.serverUrl,
    this.fit = BoxFit.contain,
    this.errorBuilder,
  }) : super(key: key);

  @override
  State<FrameStreamViewer> createState() => _FrameStreamViewerState();
}

class _FrameStreamViewerState extends State<FrameStreamViewer> {
  Timer? _timer;
  int _counter = 0;

  @override
  void initState() {
    super.initState();
    // Poll the latest frame every 150 milliseconds (~7 FPS is perfect for desk alerts)
    _timer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
      if (mounted) {
        setState(() {
          _counter++;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Append a query parameter with a counter to bypass Image network caching
    final imageUrl = '${widget.serverUrl}/frame?t=$_counter';
    return Image.network(
      imageUrl,
      gaplessPlayback: true,
      fit: widget.fit,
      errorBuilder: widget.errorBuilder ?? (context, error, stackTrace) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              "Cannot connect to the posture server stream.\nMake sure 'server.py' is running and reachable.",
              style: TextStyle(color: Colors.white, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
        );
      },
    );
  }
}
