import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class AppLogo extends StatefulWidget {
  final double size;
  final bool animate;

  const AppLogo({
    Key? key,
    this.size = 100,
    this.animate = true,
  }) : super(key: key);

  @override
  State<AppLogo> createState() => _AppLogoState();
}

class _AppLogoState extends State<AppLogo> with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _pulseAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _controller = AnimationController(
        duration: const Duration(milliseconds: 2500),
        vsync: this,
      )..repeat(reverse: true);

      _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
        CurvedAnimation(
          parent: _controller!,
          curve: Curves.easeInOut,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget logoBody = SizedBox(
      width: widget.size,
      height: widget.size,
      child: CustomPaint(
        painter: _LogoPainter(
          primaryColor: AppColors.primary,
          secondaryColor: AppColors.primaryLight,
          accentColor: AppColors.secondary,
        ),
      ),
    );

    if (widget.animate && _pulseAnimation != null) {
      return ScaleTransition(
        scale: _pulseAnimation!,
        child: logoBody,
      );
    }

    return logoBody;
  }
}

class _LogoPainter extends CustomPainter {
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;

  _LogoPainter({
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.width / 2;
    final center = Offset(radius, radius);

    // 1. Draw outer soft glowing shadow/ring
    final glowPaint = Paint()
      ..color = primaryColor.withOpacity(0.15)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(center, radius - 4, glowPaint);

    // 2. Draw modern gradient hexagonal/circular frame
    final framePaint = Paint()
      ..shader = LinearGradient(
        colors: [primaryColor, secondaryColor],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.06
      ..strokeCap = StrokeCap.round;

    // Outer alignment target ticks
    final tickPaint = Paint()
      ..color = secondaryColor.withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Draw partial circles / ticks to suggest calibration/target alignment
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 8),
      -math.pi / 4,
      math.pi / 2,
      false,
      framePaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 8),
      3 * math.pi / 4,
      math.pi / 2,
      false,
      framePaint,
    );

    // Draw alignment reticle circles
    canvas.drawCircle(center, radius - 16, tickPaint);

    // 3. Draw Stylized Aligned Human Figure / Spine
    final double modelScale = size.width / 100;
    
    // Draw shoulders (balanced, straight, premium curves)
    final shoulderPath = Path()
      ..moveTo(center.dx - 22 * modelScale, center.dy + 12 * modelScale)
      ..quadraticBezierTo(
        center.dx,
        center.dy + 4 * modelScale,
        center.dx + 22 * modelScale,
        center.dy + 12 * modelScale,
      );

    final shoulderPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * modelScale
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(shoulderPath, shoulderPaint);

    // Draw spine alignment dots (3 glowing points showing perfect balance)
    final spinePoints = [
      Offset(center.dx, center.dy - 6 * modelScale),
      Offset(center.dx, center.dy + 4 * modelScale),
      Offset(center.dx, center.dy + 14 * modelScale),
    ];

    final spineDotPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;

    for (var p in spinePoints) {
      canvas.drawCircle(p, 3.5 * modelScale, spineDotPaint);
      canvas.drawCircle(
        p,
        6 * modelScale,
        Paint()
          ..color = primaryColor.withOpacity(0.25)
          ..style = PaintingStyle.fill,
      );
    }

    // Draw head (perfectly centered top circle)
    final headCenter = Offset(center.dx, center.dy - 20 * modelScale);
    final headPaint = Paint()
      ..shader = LinearGradient(
        colors: [accentColor, accentColor.withOpacity(0.8)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromCircle(center: headCenter, radius: 9 * modelScale))
      ..style = PaintingStyle.fill;
    
    canvas.drawCircle(headCenter, 9 * modelScale, headPaint);
    
    // Add small highlight dot on the head
    canvas.drawCircle(
      Offset(headCenter.dx - 3 * modelScale, headCenter.dy - 3 * modelScale),
      2.5 * modelScale,
      Paint()..color = Colors.white.withOpacity(0.7),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
