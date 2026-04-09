import 'package:flutter/material.dart';
import '../utils/themes.dart';

class NeuralLinkBackground extends StatelessWidget {
  final Widget child;
  final bool showGridlines;

  const NeuralLinkBackground({
    super.key,
    required this.child,
    this.showGridlines = true,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Dark background
        Container(
          color: AppColors.darkBg,
        ),
        // Optional subtle grid
        if (showGridlines)
          Opacity(
            opacity: 0.05,
            child: CustomPaint(
              painter: GridPainter(),
              child: Container(),
            ),
          ),
        // Main content
        child,
      ],
    );
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.inceptionBlue
      ..strokeWidth = 1.0;

    const spacing = 40.0;

    // Vertical lines
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }

    // Horizontal lines
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(GridPainter oldDelegate) => false;
}
