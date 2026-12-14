import 'dart:math';
import 'package:flutter/material.dart';

class PingChart extends StatelessWidget {
  final List<double?> latencies;
  final double height;

  const PingChart({
    Key? key,
    required this.latencies,
    this.height = 180,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (latencies.isEmpty) {
      return Container(
        height: height,
        alignment: Alignment.center,
        child: Text(
          'No latency data yet',
          style: TextStyle(color: Colors.grey[500], fontSize: 13),
        ),
      );
    }

    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(4, 16, 8, 8),
      child: CustomPaint(
        size: Size.infinite,
        painter: _PingChartPainter(
          latencies: latencies,
          gridColor: Colors.grey[800]!,
          lineColor: Theme.of(context).primaryColor,
          textColor: Colors.grey[400]!,
        ),
      ),
    );
  }
}

class _PingChartPainter extends CustomPainter {
  final List<double?> latencies;
  final Color gridColor;
  final Color lineColor;
  final Color textColor;

  _PingChartPainter({
    required this.latencies,
    required this.gridColor,
    required this.lineColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;

    // Margin for Y-axis labels
    const double chartLeft = 40.0;
    final double chartWidth = width - chartLeft;

    // Filter values to find max (exclude nulls)
    final validValues = latencies.whereType<double>().toList();
    double maxVal = validValues.isEmpty ? 100.0 : validValues.reduce(max);
    if (maxVal < 50.0) maxVal = 50.0;
    // Add 20% breathing room at the top
    maxVal = maxVal * 1.2;

    final int pointCount = latencies.length;
    final double stepX = pointCount > 1 ? chartWidth / (pointCount - 1) : chartWidth;

    // 1. Draw Gridlines and Labels
    final Paint gridPaint = Paint()
      ..color = gridColor.withOpacity(0.2)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final Paint axisPaint = Paint()
      ..color = gridColor.withOpacity(0.4)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final TextPainter textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    // 4 Horizontal lines (0%, 33%, 66%, 100% height)
    final horizontalLines = [0.0, maxVal * 0.33, maxVal * 0.66, maxVal * 1.0];
    for (var val in horizontalLines) {
      final double y = height - (val / maxVal * height);
      
      // Draw dashed line from chartLeft to width
      const double dashWidth = 6.0;
      const double dashSpace = 4.0;
      double startX = chartLeft;
      while (startX < width) {
        canvas.drawLine(
          Offset(startX, y),
          Offset(startX + dashWidth > width ? width : startX + dashWidth, y),
          gridPaint,
        );
        startX += dashWidth + dashSpace;
      }

      // Draw horizontal coordinate label in left margin
      textPainter.text = TextSpan(
        text: '${val.round()}ms',
        style: TextStyle(
          color: textColor.withOpacity(0.7),
          fontSize: 9,
          fontWeight: FontWeight.w500,
          fontFamily: 'Courier',
        ),
      );
      textPainter.layout();
      // Center the text vertically with the grid line
      textPainter.paint(canvas, Offset(4, y - (textPainter.height / 2)));
    }

    // Draw vertical Y-axis line at chartLeft boundary
    canvas.drawLine(Offset(chartLeft, 0), Offset(chartLeft, height), axisPaint);

    if (latencies.isEmpty) return;

    // 2. Draw Lines (No filled area path, pure line chart)
    final Path linePath = Path();
    bool started = false;

    // Paint configuration
    final Paint linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final Paint timeoutPaint = Paint()
      ..color = Colors.red.withOpacity(0.4)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final Paint timeoutPointPaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;

    double lastX = chartLeft;

    for (int i = 0; i < pointCount; i++) {
      final double x = chartLeft + i * stepX;
      final double? val = latencies[i];

      if (val != null) {
        final double y = height - (val / maxVal * height);
        
        if (!started) {
          linePath.moveTo(x, y);
          started = true;
        } else {
          linePath.lineTo(x, y);
        }
        lastX = x;
      } else {
        // Draw red vertical marker for timeouts
        canvas.drawLine(Offset(x, 0), Offset(x, height), timeoutPaint);
        canvas.drawCircle(Offset(x, height - 2), 2.5, timeoutPointPaint);
        
        // Break line path if timeout happens to create a clean disconnect
        if (started) {
          canvas.drawPath(linePath, linePaint);
          linePath.reset();
          started = false;
        }
      }
    }

    if (started) {
      canvas.drawPath(linePath, linePaint);
    }

    // 3. Draw dots for valid points to make the line chart crisp
    if (pointCount < 100) {
      for (int i = 0; i < pointCount; i++) {
        final double x = chartLeft + i * stepX;
        final double? val = latencies[i];
        if (val != null) {
          final double y = height - (val / maxVal * height);
          
          // Outer border circle (theme accent color)
          final Paint outerPointPaint = Paint()
            ..color = lineColor
            ..style = PaintingStyle.fill
            ..isAntiAlias = true;
          canvas.drawCircle(Offset(x, y), 4.5, outerPointPaint);
          
          // Inner core circle (white)
          final Paint innerPointPaint = Paint()
            ..color = Colors.white
            ..style = PaintingStyle.fill
            ..isAntiAlias = true;
          canvas.drawCircle(Offset(x, y), 2.0, innerPointPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PingChartPainter oldDelegate) {
    return oldDelegate.latencies != latencies ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.textColor != textColor;
  }
}
