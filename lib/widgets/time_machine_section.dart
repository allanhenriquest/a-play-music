import 'dart:io';
import 'package:flutter/material.dart';
import 'package:music_app/core/data/daos/stats_dao.dart';
import 'package:music_app/core/data/daos/artist_dao.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/widgets/build_cover_art.dart';
import 'package:music_app/modules/artist/artist_service.dart';

class TimeMachineSection extends StatelessWidget {
  final MyAudioHandler? audioHandler;
  final int mes;
  final int ano;

  const TimeMachineSection({
    super.key, 
    required this.audioHandler, 
    required this.mes, 
    required this.ano
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _buscarDadosCompletos(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.only(top: 120),
              child: CircularProgressIndicator(color: APlayColors.accent),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.only(top: 100),
              child: Text("Erro ao carregar histórico.", style: TextStyle(color: Colors.redAccent)),
            ),
          );
        }

        final resumo = snapshot.data!['resumo'];
        final musicas = (snapshot.data!['musicas'] as List).map((m) => Musica.fromMap(m)).toList();
        final artistas = snapshot.data!['artistas'] as List<Map<String, dynamic>>;

        if (resumo['artistas_qtd'] == 0 && musicas.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.only(top: 120),
              child: Text(
                "Nenhum dado encontrado para este mês.\nComece a ouvir para gerar estatísticas!",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.blueGrey, height: 1.5),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(resumo['artistas_qtd'], resumo['artistas_anterior'], "artistas"),
            _buildCapsulaSonora(resumo, artistas, musicas),
            const SizedBox(height: 40),
            _buildRankingArtistas(artistas),
            const SizedBox(height: 40),
            _buildRankingMusicas(musicas, audioHandler),
            
            // Otimização: Espaço dinâmico para não esconder conteúdo sob o MiniPlayer
            const SizedBox(height: APlaySizes.miniPlayerHeight + 40),
          ],
        );
      },
    );
  }

  Future<Map<String, dynamic>> _buscarDadosCompletos() async {
    // Consultas otimizadas via DAO
    final resumo = await StatsDao.instance.getResumoMensal(mes, ano);
    final ranking = await StatsDao.instance.getMaquinaDoTempo(mes, ano);
    return {'resumo': resumo, 'musicas': ranking['musicas'], 'artistas': ranking['artistas']};
  }

  Widget _buildHeader(int atual, int anterior, String tipo) {
    double cresc = anterior > 0 ? ((atual - anterior) / anterior * 100) : 100;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${_obterNomeMes(mes).toLowerCase()} $ano", 
            style: const TextStyle(color: APlayColors.accent, fontWeight: FontWeight.bold, letterSpacing: 1.2)
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
              children: [
                const TextSpan(text: "Você ouviu "),
                TextSpan(text: "$atual $tipo ", style: const TextStyle(color: APlayColors.accent)),
                const TextSpan(text: "este mês."),
              ],
            ),
          ),
          if (anterior > 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text("vs $anterior no mês passado", style: const TextStyle(color: Colors.white38, fontSize: 13)),
                const SizedBox(width: 8),
                Icon(cresc >= 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, 
                     color: cresc >= 0 ? Colors.greenAccent : Colors.redAccent, size: 16),
                Text("${cresc.abs().toInt()}%", 
                     style: TextStyle(color: cresc >= 0 ? Colors.greenAccent : Colors.redAccent, fontWeight: FontWeight.bold)),
              ],
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildCapsulaSonora(Map resumo, List artistas, List musicas) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          _buildCapsuleCard("Tempo ouvindo", "${resumo['minutos']} min", Colors.greenAccent),
          if (artistas.isNotEmpty)
            _buildCapsuleCard("O preferido", artistas.first['artista'], APlayColors.accent, isArtist: true),
        ],
      ),
    );
  }

  Widget _buildCapsuleCard(String label, String value, Color color, {bool isArtist = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: APlayColors.surface.withValues(alpha: 0.5), 
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                const SizedBox(height: 6),
                Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w900), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (isArtist) _buildArtistPhoto(value, size: 55),
        ],
      ),
    );
  }

  Widget _buildArtistPhoto(String nome, {double size = 50}) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: ArtistDao.instance.getMetadadosArtista(nome),
      builder: (context, snapshot) {
        final dados = snapshot.data;
        // Tenta carregar do banco primeiro (Performance de bibliotecas grandes)
        if (dados?['foto_path'] != null) {
          return CircleAvatar(radius: size / 2, backgroundImage: FileImage(File(dados!['foto_path'])));
        } else if (dados?['foto_url'] != null) {
          return CircleAvatar(radius: size / 2, backgroundImage: NetworkImage(dados!['foto_url']));
        }

        // Caso não exista, busca na internet
        return FutureBuilder<String?>(
          future: ArtistService.buscarFotoInternet(nome),
          builder: (context, internet) {
            if (internet.hasData && internet.data != null) {
              ArtistDao.instance.upsertArtista(nome, fotoUrl: internet.data);
              return CircleAvatar(radius: size / 2, backgroundImage: NetworkImage(internet.data!));
            }
            return CircleAvatar(radius: size / 2, backgroundColor: Colors.white10, child: Icon(Icons.person, color: Colors.white24, size: size * 0.5));
          },
        );
      },
    );
  }

  Widget _buildRankingArtistas(List<Map<String, dynamic>> artistas) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 20, bottom: 12),
          child: Text("TOP ARTISTAS", style: TextStyle(color: Colors.white24, fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 10)),
        ),
        // CORREÇÃO: .toList() obrigatório para grandes coleções antes de asMap()
        ...artistas.take(5).toList().asMap().entries.map((entry) {
          final index = entry.key + 1;
          final artista = entry.value;
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            leading: SizedBox(
              width: 24,
              child: Text("$index", style: const TextStyle(color: APlayColors.accent, fontSize: 16, fontWeight: FontWeight.w900)),
            ),
            title: Text(artista['artista'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            subtitle: Text("${artista['plays']} reproduções", style: const TextStyle(color: Colors.white30, fontSize: 12)),
            trailing: _buildArtistPhoto(artista['artista'], size: 48),
          );
        }),
      ],
    );
  }

  Widget _buildRankingMusicas(List<Musica> musicas, MyAudioHandler? handler) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 20, bottom: 12),
          child: Text("TOP MÚSICAS", style: TextStyle(color: Colors.white24, fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 10)),
        ),
        // CORREÇÃO: Otimização para bibliotecas grandes com .take(5).toList()
        ...musicas.take(5).toList().asMap().entries.map((entry) {
          final index = entry.key + 1;
          final musica = entry.value;
          return ListTile(
            onTap: () => handler?.loadPlaylist(musicas, entry.key),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            leading: SizedBox(
              width: 24,
              child: Text("$index", style: const TextStyle(color: Colors.greenAccent, fontSize: 16, fontWeight: FontWeight.w900)),
            ),
            title: Text(musica.titulo, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(musica.artista, style: const TextStyle(color: Colors.white30, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: AplayCoverArt(mediaId: musica.mediaId, size: 48, borderRadius: 12),
          );
        }),
      ],
    );
  }

  String _obterNomeMes(int mes) {
    const meses = ["Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho", "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"];
    return meses[mes - 1];
  }
}