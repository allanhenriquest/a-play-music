import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; 
import 'package:music_app/core/data/daos/artist_dao.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/models/artist.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/widgets/music_tile.dart';
import 'package:music_app/widgets/build_cover_art.dart';
import 'package:music_app/widgets/album_detail_page.dart';
import 'package:music_app/modules/artist/artist_service.dart'; // Import para busca de fotos

class ArtistDetailPage extends StatefulWidget {
  final String nomeArtista;
  final MyAudioHandler audioHandler;

  const ArtistDetailPage({
    super.key, 
    required this.nomeArtista, 
    required this.audioHandler
  });

  @override
  State<ArtistDetailPage> createState() => _ArtistDetailPageState();
}

class _ArtistDetailPageState extends State<ArtistDetailPage> {
  
  /// Altera a foto do artista selecionando da galeria (Prioridade Máxima)
  Future<void> _editarFotoManual() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      await ArtistDao.instance.upsertArtista(
        widget.nomeArtista,
        fotoLocal: image.path,
      );
      if (mounted) setState(() {}); 
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: APlayColors.background,
      body: FutureBuilder<Map<String, dynamic>?>(
        future: ArtistDao.instance.getMetadadosArtista(widget.nomeArtista),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: APlayColors.accent));
          }

          final dadosLocais = snapshot.data;
          final artista = dadosLocais != null 
              ? Artista.fromMap(dadosLocais) 
              : Artista(nome: widget.nomeArtista);

          // LOGICA DE AUTO-BUSCA: Se não tem foto local nem URL salvo, busca agora
          if (artista.fotoPath == null && artista.fotoUrl == null) {
            return FutureBuilder<String?>(
              future: ArtistService.buscarFotoInternet(widget.nomeArtista),
              builder: (context, internetSnapshot) {
                if (internetSnapshot.hasData && internetSnapshot.data != null) {
                  // Salva no banco para não precisar gastar internet novamente
                  ArtistDao.instance.upsertArtista(widget.nomeArtista, fotoUrl: internetSnapshot.data);
                  return _buildContent(context, Artista(nome: widget.nomeArtista, fotoUrl: internetSnapshot.data));
                }
                return _buildContent(context, artista);
              },
            );
          }

          return _buildContent(context, artista);
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _editarFotoManual,
        backgroundColor: APlayColors.accent,
        tooltip: "Mudar Foto",
        child: const Icon(Icons.photo_camera_rounded, color: Colors.black),
      ),
    );
  }

  Widget _buildContent(BuildContext context, Artista artista) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildAppBar(context, artista),
        // Bio removida conforme solicitado para manter a UI limpa
        _buildAlbumsSection(),
        _buildTracksSection(),
        const SliverToBoxAdapter(child: SizedBox(height: APlaySizes.miniPlayerHeight)),
      ],
    );
  }

  Widget _buildAppBar(BuildContext context, Artista artista) {
    return SliverAppBar(
      expandedHeight: 420,
      pinned: true,
      stretch: true,
      backgroundColor: APlayColors.background,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: false,
        titlePadding: const EdgeInsets.only(left: 20, bottom: 20),
        title: Text(
          artista.nome, 
          style: const TextStyle(
            fontWeight: FontWeight.w900, 
            fontSize: 26,
            color: Colors.white,
            shadows: [Shadow(color: Colors.black, blurRadius: 20)]
          )
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            // PRIORIDADE: Foto Local -> Foto Internet (Deezer) -> Placeholder
            if (artista.fotoPath != null)
              Image.file(File(artista.fotoPath!), fit: BoxFit.cover)
            else if (artista.fotoUrl != null)
              Image.network(artista.fotoUrl!, fit: BoxFit.cover)
            else
              Container(
                color: APlayColors.surface, 
                child: const Icon(Icons.person, size: 140, color: Colors.white10)
              ),
            
            // Gradiente para garantir a leitura do nome do artista no topo da imagem
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.center,
                  colors: [APlayColors.background, Colors.transparent],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumsSection() {
    return SliverToBoxAdapter(
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: ArtistDao.instance.getAlbumsDoArtista(widget.nomeArtista),
        builder: (context, snapshot) {
          final albums = snapshot.data ?? [];
          if (albums.isEmpty) return const SizedBox.shrink();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Text("Álbuns", 
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              SizedBox(
                height: 210,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: albums.length,
                  itemBuilder: (context, index) {
                    final album = albums[index];
                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AlbumDetailPage(
                            albumNome: album['album'], 
                            audioHandler: widget.audioHandler
                          )
                        )
                      ),
                      child: Container(
                        width: 150,
                        margin: const EdgeInsets.only(right: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AplayCoverArt(mediaId: album['media_id'] ?? 0, size: 150, borderRadius: 15),
                            const SizedBox(height: 10),
                            Text(album['album'], 
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold), 
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text("${album['ano'] != 0 ? '${album['ano']} • ' : ''}${album['total_faixas']} faixas", 
                              style: const TextStyle(color: APlayColors.textSecondary, fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTracksSection() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: ArtistDao.instance.getMusicasDoArtista(widget.nomeArtista),
      builder: (context, snapshot) {
        final musicas = snapshot.data?.map((m) => Musica.fromMap(m)).toList() ?? [];
        if (musicas.isEmpty) return const SliverToBoxAdapter();

        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index == 0) {
                return const Padding(
                  padding: EdgeInsets.only(left: 20, top: 30, bottom: 15),
                  child: Text("Músicas Populares", 
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                );
              }
              final musica = musicas[index - 1];
              return MusicTile(
                musica: musica, 
                audioHandler: widget.audioHandler,
                onTap: () => widget.audioHandler.loadPlaylist(musicas, index - 1)
              );
            },
            childCount: musicas.length + 1,
          ),
        );
      },
    );
  }
}