import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/core/data/daos/music_dao.dart'; 
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/widgets/music_title.dart';
import 'package:music_app/widgets/build_cover_art.dart';
import 'package:music_app/widgets/mini_player.dart'; // Import necessário

class LikedSongsSection extends StatefulWidget {
  final MyAudioHandler audioHandler;
  final String termoBusca;
  final MusicSortOrder ordem;

  const LikedSongsSection({
    super.key,
    required this.audioHandler,
    this.termoBusca = "",
    this.ordem = MusicSortOrder.tituloAsc,
  });

  @override
  State<LikedSongsSection> createState() => _LikedSongsSectionState();
}

class _LikedSongsSectionState extends State<LikedSongsSection> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: APlayColors.background,
      body: Stack(
        children: [
          // 1. Conteúdo Principal com SafeArea
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildAppBar(),
                Expanded(
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: MusicDao.instance.getMusicasFiltradas(
                      busca: widget.termoBusca,
                      ordem: widget.ordem,
                      apenasFavoritos: true, 
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: APlayColors.accent));
                      }

                      final curtidas = (snapshot.data ?? [])
                          .map((m) => Musica.fromMap(m))
                          .toList();

                      if (curtidas.isEmpty) {
                        return _buildEmptyState();
                      }

                      return Column(
                        children: [
                          _buildHeader(curtidas),
                          Expanded(
                            child: ListView.builder(
                              // Espaçamento para não cobrir o último item com o MiniPlayer
                              padding: const EdgeInsets.only(bottom: APlaySizes.miniPlayerHeight + 20),
                              itemCount: curtidas.length,
                              itemBuilder: (context, index) {
                                final musica = curtidas[index];
                                return _buildTrackTile(context, musica, curtidas, index);
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // 2. Mini Player Flutuante
          _buildFloatingMiniPlayer(),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: const Text(
        "Músicas Curtidas",
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildHeader(List<Musica> musicas) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Text(
            "${musicas.length} músicas",
            style: const TextStyle(color: APlayColors.textSecondary),
          ),
          const Spacer(),
          // Executa a lista de curtidas como uma playlist
          ElevatedButton.icon(
            onPressed: () => widget.audioHandler.loadPlaylist(musicas, 0),
            icon: const Icon(Icons.play_arrow, color: Colors.black),
            label: const Text("Ouvir Todas", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: APlayColors.accent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackTile(BuildContext context, Musica musica, List<Musica> playlist, int index) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: AplayCoverArt(
        mediaId: musica.mediaId,
        size: 50,
        borderRadius: 8,
      ),
      title: MusicTitle(musica: musica, audioHandler: widget.audioHandler),
      trailing: IconButton(
        icon: const Icon(Icons.favorite, color: APlayColors.accent, size: 22),
        onPressed: () async {
          await MusicDao.instance.toggleFavorito(musica.id!, false);
          setState(() {}); 
        },
      ),
      onTap: () => widget.audioHandler.loadPlaylist(playlist, index),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 64, color: Colors.white10),
          const SizedBox(height: 16),
          const Text(
            "Ainda não curtiu nenhuma música?",
            style: TextStyle(color: APlayColors.textSecondary, fontSize: 16),
          ),
        ],
      ),
    );
  }

  // Reutiliza a lógica de animação e exibição do MiniPlayer
  Widget _buildFloatingMiniPlayer() {
    return StreamBuilder<MediaItem?>(
      stream: widget.audioHandler.mediaItem,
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
                  ? MiniPlayer(audioHandler: widget.audioHandler)
                  : const SizedBox(height: 90), 
            ),
          ),
        );
      },
    );
  }
}