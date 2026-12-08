import 'package:flutter/material.dart';

class TopFadingEdge extends StatelessWidget {
  const TopFadingEdge({super.key, required this.child, this.height = 120});

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (Rect bounds) {
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Colors.white, Colors.transparent],
            stops: [0.0, 0.45, 1.0],
          ).createShader(bounds);
        },
        child: child,
      ),
    );
  }
}
