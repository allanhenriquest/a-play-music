import 'package:flutter/material.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart'; 
import 'package:music_app/core/theme.dart';

class AplayCoverArt extends StatelessWidget {
  final int mediaId; 
  final double size;
  final double borderRadius;
  final bool highQuality; 

  const AplayCoverArt({
    super.key, 
    required this.mediaId, 
    required this.size,
    this.borderRadius = 12,
    this.highQuality = false, 
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        color: APlayColors.surface,
      ),
      child: QueryArtworkWidget(
        id: mediaId,
        type: ArtworkType.AUDIO,
        // CORREÇÃO: Aumentamos o piso de 200 para 500 para garantir nitidez no Mural
        size: highQuality ? 800 : 500, 
        format: ArtworkFormat.JPEG,
        quality: 100, 
        artworkBorder: BorderRadius.circular(borderRadius),
        artworkFit: BoxFit.cover,
        nullArtworkWidget: Icon(Icons.music_note, color: APlayColors.accent, size: size * 0.5),
        keepOldArtwork: true,
      ),
    );
  }
}