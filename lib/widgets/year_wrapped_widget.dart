import 'package:flutter/material.dart';
import 'package:music_app/core/data/daos/stats_dao.dart'; // NOVO: Import do DAO de estatísticas
import 'package:music_app/core/theme.dart';

class YearWrappedWidget extends StatelessWidget {
  final int ano;

  const YearWrappedWidget({super.key, required this.ano});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      // ATUALIZADO: Busca os dados do Wrapped através do StatsDao
      future: StatsDao.instance.getWrappedAnual(ano),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: APlayColors.accent));
        }

        if (!snapshot.hasData || (snapshot.data!['musicas'] as List).isEmpty) {
          return const SizedBox.shrink();
        }

        final dados = snapshot.data!;
        final ritmos = dados['ritmos'] as List<Map<String, dynamic>>;
        final musicas = dados['musicas'] as List<Map<String, dynamic>>;
        final topAlbums = dados['topAlbums'] as List<Map<String, dynamic>>;
        final artistas = dados['artistas'] as List<Map<String, dynamic>>; // NOVA LISTA PROCESSADA

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [APlayColors.surface, APlayColors.background],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: APlayColors.accent.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "A-PLAY WRAPPED",
                style: TextStyle(
                  color: APlayColors.accent, 
                  fontWeight: FontWeight.w900, 
                  fontSize: 12,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "O seu ano em música",
                style: TextStyle(color: APlayColors.textPrimary, fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),
              
              _buildStat("MINUTOS OUVIDOS", "${dados['minutos']}"),
              const SizedBox(height: 25),

              // SEÇÃO DE RITMOS
              const Text(
                "OS SEUS RITMOS", 
                style: TextStyle(color: APlayColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ritmos.map((r) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: APlayColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: APlayColors.accent.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    r['genero'] ?? "Vários",
                    style: const TextStyle(color: APlayColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                )).toList(),
              ),

              const SizedBox(height: 30),

              // NOVA SEÇÃO: TOP 5 ARTISTAS (Com feats separados)
              const Text(
                "ARTISTAS NO TOPO", 
                style: TextStyle(color: APlayColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
              const SizedBox(height: 12),
              ...artistas.asMap().entries.map((entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Text(
                      "${entry.key + 1}", 
                      style: const TextStyle(color: APlayColors.accent, fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Text(
                        entry.value['artista'],
                        style: const TextStyle(color: APlayColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      "${entry.value['plays']} plays",
                      style: const TextStyle(color: APlayColors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              )),

              const SizedBox(height: 30),

              // SEÇÃO: TOP 5 ÁLBUNS
              const Text(
                "ÁLBUNS NO TOPO", 
                style: TextStyle(color: APlayColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
              const SizedBox(height: 12),
              ...topAlbums.asMap().entries.map((entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Text(
                      "${entry.key + 1}", 
                      style: const TextStyle(color: APlayColors.accent, fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.value['album'],
                            style: const TextStyle(color: APlayColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            entry.value['artista'],
                            style: const TextStyle(color: APlayColors.textSecondary, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),

              const SizedBox(height: 30),

              // SEÇÃO: TOP MÚSICAS
              const Text(
                "MÚSICAS NO TOPO", 
                style: TextStyle(color: APlayColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
              const SizedBox(height: 12),
              ...musicas.asMap().entries.map((entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Text(
                      "${entry.key + 1}", 
                      style: const TextStyle(color: APlayColors.accent, fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Text(
                        entry.value['titulo'],
                        style: const TextStyle(color: APlayColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              )),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: APlayColors.textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
        Text(
          value, 
          style: const TextStyle(color: APlayColors.textPrimary, fontSize: 48, fontWeight: FontWeight.w900, letterSpacing: -2),
        ),
      ],
    );
  }
}