import 'package:flutter/material.dart';
import 'package:music_app/core/data/daos/stats_dao.dart'; // NOVO: Import do DAO de estatísticas
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/widgets/music_tile.dart';

class MostPlayedSection extends StatelessWidget {
  final MyAudioHandler? audioHandler;

  const MostPlayedSection({super.key, required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          child: Row(
            children: [
              Icon(Icons.trending_up_rounded, color: Colors.blueAccent, size: 22),
              SizedBox(width: 8),
              Text(
                "Mais Tocadas",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        FutureBuilder<List<Map<String, dynamic>>>(
          // ATUALIZADO: Consulta o ranking geral através do StatsDao
          future: StatsDao.instance.getMaisOuvidasGeral(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
            }

            final data = snapshot.data ?? [];
            if (data.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  "As músicas que você mais ouvir aparecerão aqui.",
                  style: TextStyle(color: Colors.blueGrey, fontSize: 13),
                ),
              );
            }

            final musicas = data.map((m) => Musica.fromMap(m)).toList();

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: musicas.length,
              itemBuilder: (context, index) {
                final musica = musicas[index];
                // Mostra a posição no ranking como um pequeno badge ou texto
                return Stack(
                  children: [
                    MusicTile(
                      musica: musica,
                      onTap: () => audioHandler?.loadPlaylist(musicas, index),
                    ),
                    Positioned(
                      right: 30,
                      top: 20,
                      child: Text(
                        "#${index + 1}",
                        style: TextStyle(
                          color: Colors.blueAccent.withValues(alpha: 0.3),
                          fontWeight: FontWeight.w900, 
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}