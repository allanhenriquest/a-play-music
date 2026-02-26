import 'dart:io';
import 'package:flutter/material.dart';
import 'package:music_app/core/data/daos/artist_dao.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/modules/artist/artist_detail_page.dart';
import 'package:music_app/modules/artist/artist_service.dart';

class ArtistsView extends StatefulWidget {
  final MyAudioHandler audioHandler;
  const ArtistsView({super.key, required this.audioHandler});

  @override
  State<ArtistsView> createState() => _ArtistsViewState();
}

class _ArtistsViewState extends State<ArtistsView> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: ArtistDao.instance.getAllArtistas(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final artistas = snapshot.data!;
        if (artistas.isEmpty) {
          return const Center(child: Text("Sincronize a biblioteca para ver artistas.", style: TextStyle(color: Colors.blueGrey)));
        }

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: APlaySizes.miniPlayerHeight, top: 10),
          itemCount: artistas.length,
          itemBuilder: (context, index) {
            final artista = artistas[index];
            final String nome = artista['nome'];
            
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              leading: _buildArtistAvatar(artista),
              title: Text(nome, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              subtitle: const Text("Artista", style: TextStyle(color: Colors.blueGrey, fontSize: 12)),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ArtistDetailPage(nomeArtista: nome, audioHandler: widget.audioHandler)),
                );
                setState(() {}); 
              },
            );
          },
        );
      },
    );
  }

  Widget _buildArtistAvatar(Map<String, dynamic> artista) {
    // Se já tem foto (local ou URL), exibe imediatamente
    if (artista['foto_path'] != null) {
      return CircleAvatar(radius: 30, backgroundImage: FileImage(File(artista['foto_path'])));
    } else if (artista['foto_url'] != null) {
      return CircleAvatar(radius: 30, backgroundImage: NetworkImage(artista['foto_url']));
    }

    // Se não tem, busca na internet de forma preguiçosa (Lazy Load) para poupar dados
    return FutureBuilder<String?>(
      future: ArtistService.buscarFotoInternet(artista['nome']),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          // Salva no banco para não precisar buscar novamente
          ArtistDao.instance.upsertArtista(artista['nome'], fotoUrl: snapshot.data);
          return CircleAvatar(radius: 30, backgroundImage: NetworkImage(snapshot.data!));
        }
        return const CircleAvatar(radius: 30, backgroundColor: APlayColors.surface, child: Icon(Icons.person, color: Colors.white10));
      },
    );
  }
}