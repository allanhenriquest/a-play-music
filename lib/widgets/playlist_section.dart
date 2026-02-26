import 'dart:io';
import 'package:flutter/material.dart';
import 'package:music_app/core/database.dart';
import 'package:music_app/data/models/playlist.dart'; 
import 'package:music_app/data/services/audio_handler.dart'; 
import 'package:music_app/widgets/create_playlist_dialog.dart';
import 'package:music_app/modules/playlists/playlist_detail_page.dart'; 

class PlaylistSection extends StatefulWidget {
  // RESTAURADO: O parâmetro do audioHandler
  final MyAudioHandler audioHandler; 

  const PlaylistSection({super.key, required this.audioHandler});

  @override
  State<PlaylistSection> createState() => _PlaylistSectionState();
}

class _PlaylistSectionState extends State<PlaylistSection> {
  Future<List<Playlist>> _fetchPlaylists() async {
    final db = DatabaseProvider.instance;
    final maps = await (await db.database).query('playlists'); 
    return maps.map((m) => Playlist.fromMap(m)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        const SizedBox(height: 15),
        SizedBox(
          height: 195,
          child: FutureBuilder<List<Playlist>>(
            future: _fetchPlaylists(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
              }

              final playlists = snapshot.data ?? [];

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: playlists.length + 1, 
                itemBuilder: (context, index) {
                  if (index == 0) return _buildCreateButton(context);
                  
                  final playlist = playlists[index - 1];
                  return _buildPlaylistCard(context, playlist);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        "Suas Playlists",
        style: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCreateButton(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        // MANTIDA A CORREÇÃO DO INT: Agora não vai mais travar a tela
        final createdId = await showDialog<int>(
          context: context,
          builder: (context) => const CreatePlaylistDialog(),
        );
        if (createdId != null) setState(() {}); 
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 15),
        decoration: BoxDecoration(
          color: Colors.blueAccent.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.1)),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: Colors.blueAccent, size: 42),
            SizedBox(height: 8),
            Text("Nova Playlist", style: TextStyle(color: Colors.blueGrey, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistCard(BuildContext context, Playlist playlist) {
    return GestureDetector(
      // RESTAURADO: Clicar no card abre a tela da Playlist passando o audioHandler
      onTap: () async {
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
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF001D3D), 
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                  image: playlist.capaPath != null 
                      ? DecorationImage(image: FileImage(File(playlist.capaPath!)), fit: BoxFit.cover) 
                      : null,
                ),
                child: playlist.capaPath == null 
                    ? const Center(child: Icon(Icons.playlist_play_rounded, color: Colors.blueAccent, size: 48)) 
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              playlist.nome,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Text(
              "Coleção A-Play",
              style: TextStyle(color: Colors.blueGrey, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}