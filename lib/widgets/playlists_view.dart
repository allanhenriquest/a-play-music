import 'dart:io';
import 'package:flutter/material.dart';
import 'package:music_app/core/data/daos/playlist_dao.dart'; // ATUALIZADO: Import do DAO
import 'package:music_app/core/theme.dart';
import 'package:music_app/data/models/playlist.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/widgets/create_playlist_dialog.dart';
import 'package:music_app/modules/playlists/playlist_detail_page.dart';

class PlaylistsView extends StatefulWidget {
  final MyAudioHandler audioHandler;

  const PlaylistsView({super.key, required this.audioHandler});

  @override
  State<PlaylistsView> createState() => _PlaylistsViewState();
}

class _PlaylistsViewState extends State<PlaylistsView> {
  bool _isGridView = true;

  /// Busca as playlists utilizando o PlaylistDao centralizado
  Future<List<Playlist>> _fetchPlaylists() async {
    final maps = await PlaylistDao.instance.getAllPlaylists();
    return maps.map((m) => Playlist.fromMap(m)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: FutureBuilder<List<Playlist>>(
            future: _fetchPlaylists(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: APlayColors.accent));
              }

              final playlists = snapshot.data ?? [];

              if (playlists.isEmpty) {
                return const Center(
                  child: Text(
                    "Nenhuma playlist criada.",
                    style: TextStyle(color: APlayColors.textSecondary),
                  ),
                );
              }

              return SafeArea(
                bottom: false,
                child: _isGridView 
                  ? _buildGridView(playlists) 
                  : _buildListView(playlists),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Botão "Nova Playlist"
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: APlayColors.accent.withValues(alpha: 0.15),
              foregroundColor: APlayColors.accent,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text("Nova Playlist", style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () async {
              // ATUALIZADO: O diálogo agora retorna o ID (int) da playlist gerada
              final createdId = await showDialog<int>(
                context: context,
                builder: (context) => const CreatePlaylistDialog(),
              );
              if (createdId != null) setState(() {}); 
            },
          ),
          // Alternar entre Grade e Lista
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

  Widget _buildGridView(List<Playlist> playlists) {
    return GridView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: APlaySizes.miniPlayerHeight), // Substitui 110 por APlaySizes.miniPlayerHeight
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 20,
        childAspectRatio: 0.72, 
      ),
      itemCount: playlists.length,
      itemBuilder: (context, index) {
        final playlist = playlists[index];
        return _buildGridCard(playlist);
      },
    );
  }

  Widget _buildGridCard(Playlist playlist) {
    return GestureDetector(
      onTap: () => _navigateToPlaylist(playlist),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF001D3D),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 10, offset: const Offset(0, 4))
                ],
                image: playlist.capaPath != null 
                    ? DecorationImage(image: FileImage(File(playlist.capaPath!)), fit: BoxFit.cover) 
                    : null,
              ),
              child: playlist.capaPath == null 
                  ? const Center(child: Icon(Icons.playlist_play_rounded, color: APlayColors.accent, size: 60)) 
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            playlist.nome,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const Text(
            "Coleção A-Play",
            style: TextStyle(color: APlayColors.textSecondary, fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildListView(List<Playlist> playlists) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: APlaySizes.miniPlayerHeight), // Substitui 110 por APlaySizes.miniPlayerHeight
      itemCount: playlists.length,
      itemBuilder: (context, index) {
        final playlist = playlists[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: const Color(0xFF001D3D),
              borderRadius: BorderRadius.circular(10),
              image: playlist.capaPath != null 
                  ? DecorationImage(image: FileImage(File(playlist.capaPath!)), fit: BoxFit.cover) 
                  : null,
            ),
            child: playlist.capaPath == null 
                ? const Center(child: Icon(Icons.playlist_play_rounded, color: APlayColors.accent)) 
                : null,
          ),
          title: Text(
            playlist.nome,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: const Text(
            "Coleção A-Play",
            style: TextStyle(color: APlayColors.textSecondary, fontSize: 12),
          ),
          onTap: () => _navigateToPlaylist(playlist),
        );
      },
    );
  }

  void _navigateToPlaylist(Playlist playlist) async {
    final bool? changed = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PlaylistDetailPage(
          playlist: playlist,
          audioHandler: widget.audioHandler,
        ),
      ),
    );
    if (changed == true) setState(() {});
  }
}