import 'package:flutter/material.dart';

import 'package:notifyloop/core/theme/app_theme.dart';

class NotifyloopLogo extends StatelessWidget {
  const NotifyloopLogo({super.key, this.size = 42});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _NotifyloopLogoPainter()),
  );
}

class _NotifyloopLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final markRect = Rect.fromLTWH(
      size.width * .20,
      size.height * .27,
      size.width * .60,
      size.height * .55,
    );
    final stroke = size.width * .065;

    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, Radius.circular(size.width * .27)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.navy, AppTheme.purple],
        ).createShader(bounds),
    );

    final outline = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawRRect(
      RRect.fromRectAndRadius(markRect, Radius.circular(size.width * .10)),
      outline,
    );

    final headerY = size.height * .45;
    canvas.drawLine(
      Offset(size.width * .22, headerY),
      Offset(size.width * .78, headerY),
      outline,
    );

    for (final x in [.39, .61]) {
      canvas.drawLine(
        Offset(size.width * x, size.height * .19),
        Offset(size.width * x, size.height * .34),
        outline,
      );
    }

    final check = Path()
      ..moveTo(size.width * .34, size.height * .59)
      ..lineTo(size.width * .46, size.height * .69)
      ..lineTo(size.width * .68, size.height * .51);
    canvas.drawPath(check, outline);
  }

  @override
  bool shouldRepaint(covariant _NotifyloopLogoPainter oldDelegate) => false;
}
