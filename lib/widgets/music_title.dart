import 'package:flutter/material.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/modules/artist/artist_detail_page.dart';

class MusicTitle extends StatelessWidget {
  final Musica musica;
  final MyAudioHandler? audioHandler;

  const MusicTitle({
    super.key, 
    required this.musica, 
    this.audioHandler,
  });

  // lib/widgets/music_title.dart

// Altere a linha da RegExp para esta versão menos agressiva:
static final RegExp _separador = RegExp(r'[;]|\s/\s|\sfeat\.?\s|\sft\.?\s', caseSensitive: false);

  @override
  Widget build(BuildContext context) {
    final List<String> nomesArtistas = musica.artista
        .split(_separador)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min, // Garante que a coluna ocupe o mínimo possível
      children: [
        Text(
          musica.titulo,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        
        // CORREÇÃO: Scroll horizontal em vez de Wrap vertical para evitar overflow
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: nomesArtistas.asMap().entries.map((entry) {
              final int idx = entry.key;
              final String nome = entry.value;

              return GestureDetector(
                onTap: () {
                  if (audioHandler != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ArtistDetailPage(
                          nomeArtista: nome,
                          audioHandler: audioHandler!,
                        ),
                      ),
                    );
                  }
                },
                child: Text(
                  "$nome${idx < nomesArtistas.length - 1 ? ", " : ""}",
                  style: TextStyle(
                    color: Colors.blueGrey.withValues(alpha: 0.8), 
                    fontSize: 13,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}