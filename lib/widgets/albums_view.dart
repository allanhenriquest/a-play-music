import 'package:flutter/material.dart';
import 'package:music_app/core/data/daos/music_dao.dart'; // NOVO: Import do DAO de músicas e do MusicSortOrder
import 'package:music_app/core/theme.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/widgets/album_detail_page.dart';
import 'package:music_app/widgets/build_cover_art.dart';

class AlbumsView extends StatefulWidget {
  final MyAudioHandler? audioHandler;
  final String termoBusca;
  final MusicSortOrder ordem; // Recebe a ordem v10 da HomePage

  const AlbumsView({
    super.key, 
    this.audioHandler, 
    this.termoBusca = "",
    required this.ordem, 
  });

  @override
  State<AlbumsView> createState() => _AlbumsViewState();
}

class _AlbumsViewState extends State<AlbumsView> {
  bool _isGridView = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildToggleBar(),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            // ATUALIZADO: Consulta o banco usando o novo DAO
            future: MusicDao.instance.getAlbums(
              busca: widget.termoBusca, 
              ordem: widget.ordem
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: APlayColors.accent));
              }

              final albums = snapshot.data ?? [];

              if (albums.isEmpty) {
                return Center(
                  child: Text(
                    widget.termoBusca.isEmpty ? "Nenhum álbum encontrado" : "Nenhum resultado para '${widget.termoBusca}'",
                    style: const TextStyle(color: APlayColors.textSecondary),
                  ),
                );
              }

              return SafeArea(
                bottom: false,
                child: _isGridView 
                  ? _buildAlbumGrid(albums) 
                  : _buildAlbumList(albums),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildToggleBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          IconButton(
            icon: Icon(
              _isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded,
              color: APlayColors.accent,
            ),
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
        ],
      ),
    );
  }

  Widget _buildAlbumGrid(List<Map<String, dynamic>> albums) {
    return GridView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: APlaySizes.miniPlayerHeight), // Substitui 110 por APlaySizes.miniPlayerHeight
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 20,
        childAspectRatio: 0.72, // Ajustado para acomodar o ano
      ),
      itemCount: albums.length,
      itemBuilder: (context, index) => _buildAlbumCard(context, albums[index]),
    );
  }

  Widget _buildAlbumList(List<Map<String, dynamic>> albums) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: APlaySizes.miniPlayerHeight), // Substitui 110 por APlaySizes.miniPlayerHeight,
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final album = albums[index];
        final int ano = album['ano_lancamento'] ?? 0;

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: AplayCoverArt(
            mediaId: album['media_id'] ?? 0,
            size: 50,
            borderRadius: 8,
          ),
          title: Text(
            album['album'] ?? "Desconhecido",
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          // Exibe o Ano de Lançamento na legenda da lista
          subtitle: Text(
            "${album['artista']} • ${ano > 0 ? '$ano • ' : ''}${album['total_faixas']} faixas",
            style: const TextStyle(color: APlayColors.textSecondary, fontSize: 12),
          ),
          onTap: () => _navigateToAlbum(context, album['album']),
        );
      },
    );
  }

  Widget _buildAlbumCard(BuildContext context, Map<String, dynamic> album) {
    final String albumNome = album['album'] ?? "Desconhecido";
    final int ano = album['ano_lancamento'] ?? 0;

    return GestureDetector(
      onTap: () => _navigateToAlbum(context, albumNome),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: AplayCoverArt(
              mediaId: album['media_id'] ?? 0,
              size: 200,
              borderRadius: 24,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            albumNome,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          // Exibe o Artista e o Ano na Grade
          Text(
            "${album['artista']}${ano > 0 ? ' • $ano' : ''}",
            style: const TextStyle(color: APlayColors.textSecondary, fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _navigateToAlbum(BuildContext context, String? albumNome) {
    if (albumNome == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AlbumDetailPage(
          albumNome: albumNome,
          audioHandler: widget.audioHandler,
        ),
      ),
    );
  }
}