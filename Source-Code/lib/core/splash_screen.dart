import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:notifyloop/core/theme/app_theme.dart';
import 'package:notifyloop/core/widgets/notifyloop_logo.dart';
import 'package:notifyloop/features/onboarding/onboarding_screen.dart';
import 'package:notifyloop/features/bookings/notifyloop_screen.dart';
import 'package:notifyloop/services/onboarding_store.dart';

class NotifyloopSplashScreen extends StatefulWidget {
  const NotifyloopSplashScreen({super.key});

  @override
  State<NotifyloopSplashScreen> createState() => _NotifyloopSplashScreenState();
}

class _NotifyloopSplashScreenState extends State<NotifyloopSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _loopTurns;
  late final Animation<double> _wordmarkOpacity;
  late final Animation<Offset> _wordmarkOffset;
  bool _didNavigate = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2300),
    )..addStatusListener(_handleAnimationStatus);

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.05, 0.48, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: .76, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.02, 0.55, curve: Curves.easeOutBack),
      ),
    );
    _loopTurns = Tween<double>(begin: -.08, end: .92).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.9, curve: Curves.easeInOutCubic),
      ),
    );
    _wordmarkOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.32, 0.7, curve: Curves.easeOut),
    );
    _wordmarkOffset =
        Tween<Offset>(begin: const Offset(0, .18), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.3, 0.72, curve: Curves.easeOutCubic),
          ),
        );

    _controller.forward();
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted || _didNavigate) return;
    _didNavigate = true;
    unawaited(_routeFromSplash());
  }

  Future<void> _routeFromSplash() async {
    final onboardingComplete = await OnboardingStore().hasCompleted();
    if (!mounted) return;
    final destination = onboardingComplete
        ? const NotifyloopScreen()
        : const OnboardingScreen();
    Navigator.of(context).pushReplacement<void, void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 480),
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              ),
              child: child,
            ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final progress = Curves.easeInOutCubic.transform(_controller.value);
        final gradientStart = Color.lerp(
          AppTheme.navy,
          AppTheme.purple,
          progress,
        )!;
        final gradientEnd = Color.lerp(
          AppTheme.purple,
          AppTheme.pink,
          progress,
        )!;

        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [gradientStart, gradientEnd],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: 216,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RotationTransition(
                          turns: _loopTurns,
                          child: const CustomPaint(
                            size: Size.square(216),
                            painter: _NotifyloopOrbitPainter(),
                          ),
                        ),
                        FadeTransition(
                          opacity: _logoOpacity,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: const NotifyloopLogo(size: 104),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SlideTransition(
                    position: _wordmarkOffset,
                    child: FadeTransition(
                      opacity: _wordmarkOpacity,
                      child: Column(
                        children: [
                          Text(
                            'Notifyloop',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.8,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Every event, in sync.',
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: Colors.white.withValues(alpha: .82),
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _NotifyloopOrbitPainter extends CustomPainter {
  const _NotifyloopOrbitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * .43;
    final arcRect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .58)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    _drawLoopArc(canvas, arcRect, paint, -2.72, 2.02, center, radius);
    _drawLoopArc(canvas, arcRect, paint, .42, 2.02, center, radius);
  }

  void _drawLoopArc(
    Canvas canvas,
    Rect arcRect,
    Paint strokePaint,
    double startAngle,
    double sweepAngle,
    Offset center,
    double radius,
  ) {
    canvas.drawArc(arcRect, startAngle, sweepAngle, false, strokePaint);

    final endAngle = startAngle + sweepAngle;
    final tip = Offset(
      center.dx + radius * math.cos(endAngle),
      center.dy + radius * math.sin(endAngle),
    );
    final tangent = endAngle + math.pi / 2;
    final arrowLength = radius * .15;
    final arrowWidth = radius * .09;
    final base = Offset(
      tip.dx - arrowLength * math.cos(tangent),
      tip.dy - arrowLength * math.sin(tangent),
    );
    final side = Offset(
      arrowWidth * math.cos(tangent + math.pi / 2),
      arrowWidth * math.sin(tangent + math.pi / 2),
    );
    final arrow = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(base.dx + side.dx, base.dy + side.dy)
      ..lineTo(base.dx - side.dx, base.dy - side.dy)
      ..close();

    canvas.drawPath(
      arrow,
      Paint()
        ..color = strokePaint.color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _NotifyloopOrbitPainter oldDelegate) => false;
}
