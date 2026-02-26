import 'package:flutter/material.dart';
import 'package:music_app/core/data/daos/music_dao.dart'; // NOVO: Import do DAO de músicas
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/widgets/music_tile.dart';

class FavoritesRecentSection extends StatelessWidget {
  final MyAudioHandler? audioHandler;

  const FavoritesRecentSection({super.key, required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.favorite_rounded, color: Colors.redAccent, size: 22),
              SizedBox(width: 8),
              Text(
                "Favoritos Recentes",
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
          // ATUALIZADO: Chama o método através do MusicDao
          future: MusicDao.instance.getFavoritosRecentes(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Text(
                  "Suas músicas favoritas aparecerão aqui.",
                  style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                ),
              );
            }

            final musicas = snapshot.data!.map((m) => Musica.fromMap(m)).toList();

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: musicas.length,
              itemBuilder: (context, index) {
                return MusicTile(
                  musica: musicas[index],
                  onTap: () => audioHandler?.loadPlaylist(musicas, index),
                );
              },
            );
          },
        ),
      ],
    );
  }
}