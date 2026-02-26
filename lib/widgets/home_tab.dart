import 'package:flutter/material.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/widgets/playlist_section.dart';
import 'package:music_app/widgets/favorites_recent_section.dart';
import 'package:music_app/widgets/most_played_section.dart';
import 'package:music_app/widgets/monthly_receipt_widget.dart';

class HomeTab extends StatelessWidget {
  final MyAudioHandler audioHandler;
  final List<Musica> musicas;

  const HomeTab({super.key, required this.audioHandler, required this.musicas});

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    final mesAtual = agora.month;
    final anoAtual = agora.year;

    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 20),
        children: [
          // 1. Playlists Manuais
          PlaylistSection(audioHandler: audioHandler),

          const SizedBox(height: 30),

          // 2. Favoritos Recentes
          FavoritesRecentSection(audioHandler: audioHandler),

          const SizedBox(height: 30),

          // 3. Recibo do Mês
          // CORREÇÃO: isPage definido como false para desativar o Scaffold e evitar erro de 'Infinite Size'
          MonthlyReceiptWidget(mes: mesAtual, ano: anoAtual, isPage: false),

          const SizedBox(height: 30),

          // 4. Ranking Geral
          MostPlayedSection(audioHandler: audioHandler),

          const SizedBox(height: APlaySizes.miniPlayerHeight), 
        ],
      ),
      
    );
  }
}