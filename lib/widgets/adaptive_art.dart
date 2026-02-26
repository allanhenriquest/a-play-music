import 'package:flutter/material.dart';

class AdaptiveArt extends StatelessWidget {
  final double size;
  final Color glowColor;

  const AdaptiveArt({super.key, required this.size, required this.glowColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            // CORREÇÃO: .withValues substitui .withOpacity
            color: glowColor.withValues(alpha: 0.3),
            blurRadius: 20,
            spreadRadius: 2,
          )
        ],
        gradient: const LinearGradient(
          colors: [Color(0xFF001D3D), Color(0xFF003566)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Icon(Icons.music_note, color: Colors.blueAccent, size: 30),
    );
  }
}