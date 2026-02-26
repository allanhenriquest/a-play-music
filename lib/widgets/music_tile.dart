import 'package:flutter/material.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/widgets/music_title.dart'; 
import 'package:music_app/widgets/build_cover_art.dart';
import 'package:music_app/widgets/add_to_playlist_sheet.dart';
import 'package:music_app/data/services/audio_handler.dart'; // NOVO: Import para o handler

class MusicTile extends StatelessWidget {
  final Musica musica;
  final VoidCallback onTap;
  final MyAudioHandler? audioHandler; // ADICIONADO: Para suportar a navegação do artista

  const MusicTile({
    super.key, 
    required this.musica, 
    required this.onTap,
    this.audioHandler, // Novo parâmetro opcional
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blueAccent.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              _buildLeading(),
              const SizedBox(width: 16),
              Expanded(
                // ATUALIZADO: Agora repassa o handler para o título
                child: MusicTitle(
                  musica: musica, 
                  audioHandler: audioHandler,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.blueGrey),
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    builder: (context) => FractionallySizedBox(
                      heightFactor: 0.6,
                      child: AddToPlaylistSheet(musicas: [musica])
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeading() {
    return AplayCoverArt(
      mediaId: musica.mediaId, 
      size: 52,
      borderRadius: 10,
    );
  }
}