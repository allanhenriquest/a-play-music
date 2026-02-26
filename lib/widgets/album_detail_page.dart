import 'package:flutter/material.dart';
import 'package:music_app/core/data/daos/music_dao.dart'; // NOVO: Import do DAO de músicas
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/widgets/build_cover_art.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_app/widgets/mini_player.dart';

class AlbumDetailPage extends StatelessWidget {
  final String albumNome;
  final MyAudioHandler? audioHandler;

  const AlbumDetailPage({super.key, required this.albumNome, this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: APlayColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        // ATUALIZADO: Usando o MusicDao em vez do DatabaseProvider
        future: MusicDao.instance.getMusicasPorAlbum(albumNome),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final musicas = snapshot.data!.map((m) => Musica.fromMap(m)).toList();
          final String artista = musicas.isNotEmpty ? musicas.first.artista : "Desconhecido";
          
          // Obtemos o mediaId da primeira música para carregar a capa do álbum
          final int mediaIdCapa = musicas.isNotEmpty ? musicas.first.mediaId : 0;

          // Usamos o Stack para colocar o Mini Player por cima
          return Stack(
            children: [
              Column(
                children: [
                  _buildAlbumHeader(mediaIdCapa, albumNome, artista, musicas.length),
                  const SizedBox(height: 20),
                  _buildActionButtons(musicas),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: APlayColors.surface.withValues(alpha: 0.3),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                      ),
                      child: ListView.builder(
                        // Espaço no fundo para o mini player não cobrir a última música
                        padding: const EdgeInsets.only(top: 15, bottom: 100), 
                        itemCount: musicas.length,
                        itemBuilder: (context, index) {
                          final musica = musicas[index];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 4),
                            leading: SizedBox(
                              width: 30,
                              child: Text(
                                musica.track > 0 ? "${musica.track}" : "${index + 1}", 
                                style: const TextStyle(color: APlayColors.textSecondary, fontWeight: FontWeight.bold)
                              ),
                            ),
                            title: Text(musica.titulo, 
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(musica.artista, style: const TextStyle(color: APlayColors.textSecondary, fontSize: 13)),
                            trailing: Text(musica.duracaoFormatada,
                              style: const TextStyle(color: APlayColors.textSecondary, fontSize: 12)),
                            onTap: () => audioHandler?.loadPlaylist(musicas, index),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
              
              // CAMADA 2: O Mini Player flutuante
              _buildFloatingMiniPlayer(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAlbumHeader(int mediaId, String nome, String artista, int total) {
    return Column(
      children: [
        AplayCoverArt(mediaId: mediaId, size: 200, borderRadius: 35),
        const SizedBox(height: 15),
        Text(nome, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        Text(artista, style: const TextStyle(color: APlayColors.textSecondary, fontSize: 16)),
        Text("$total faixas", style: const TextStyle(color: APlayColors.textSecondary, fontSize: 12)),
      ],
    );
  }

  Widget _buildActionButtons(List<Musica> musicas) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          StreamBuilder<PlaybackState>(
            stream: audioHandler?.playbackState,
            builder: (context, snapshot) {
              final isShuffle = snapshot.data?.shuffleMode == AudioServiceShuffleMode.all;
              return IconButton(
                icon: Icon(Icons.shuffle, color: isShuffle ? APlayColors.accent : Colors.blueGrey), 
                onPressed: () async {
                  await audioHandler?.setShuffleMode(
                    isShuffle ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all
                  );
                  if (musicas.isNotEmpty) audioHandler?.loadPlaylist(musicas, 0);
                }
              );
            }
          ),
          const SizedBox(width: 10),
          FloatingActionButton.small(
            backgroundColor: Colors.white,
            onPressed: () {
              audioHandler?.setShuffleMode(AudioServiceShuffleMode.none);
              audioHandler?.loadPlaylist(musicas, 0);
            },
            child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingMiniPlayer() {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler?.mediaItem,
      builder: (context, snapshot) {
        final bool hasMedia = snapshot.hasData && snapshot.data != null;

        return AnimatedPositioned(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          left: 0,
          right: 0,
          bottom: hasMedia ? 0 : -150, 
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: hasMedia 
                  ? MiniPlayer(audioHandler: audioHandler)
                  : const SizedBox(height: 90), 
            ),
          ),
        );
      },
    );
  }
}