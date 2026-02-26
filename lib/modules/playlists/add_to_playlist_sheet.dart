import 'dart:io';
import 'package:flutter/material.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/models/playlist.dart';
import 'package:music_app/core/data/daos/playlist_dao.dart'; // Import da nova arquitetura
import 'package:music_app/widgets/create_playlist_dialog.dart';

class AddToPlaylistSheet extends StatefulWidget {
  final List<Musica> musicas;

  const AddToPlaylistSheet({super.key, required this.musicas});

  @override
  State<AddToPlaylistSheet> createState() => _AddToPlaylistSheetState();
}

class _AddToPlaylistSheetState extends State<AddToPlaylistSheet> {
  List<Playlist> _playlists = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _carregarPlaylists();
  }

  Future<void> _carregarPlaylists() async {
    // Busca as playlists utilizando o novo DAO
    final maps = await PlaylistDao.instance.getAllPlaylists();
    setState(() {
      _playlists = maps.map((m) => Playlist.fromMap(m)).toList();
      _isLoading = false;
    });
  }

  Future<void> _adicionar(int playlistId) async {
    // Extrai apenas os IDs das músicas selecionadas
    final ids = widget.musicas.map((m) => m.id!).toList();
    
    // Adiciona ao banco através do DAO
    await PlaylistDao.instance.adicionarMusicasAPlaylist(playlistId, ids);
    
    // CORREÇÃO: Usar apenas 'mounted' em vez de 'context.mounted' 
    // dentro de classes State para satisfazer o linter do Flutter
    if (!mounted) return;
    
    // Fecha a janela inferior
    Navigator.pop(context);
    
    // Mostra a notificação de sucesso
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("${widget.musicas.length} música(s) adicionada(s) à playlist!"),
        backgroundColor: APlayColors.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: APlayColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        children: [
          // Tracinho decorativo superior
          Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.only(top: 10, bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          
          const Text(
            "Adicionar à Playlist",
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          
          // Botão "Nova Playlist"
          ListTile(
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: APlayColors.accent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.add_rounded, color: APlayColors.accent, size: 30),
            ),
            title: const Text("Nova Playlist", style: TextStyle(color: APlayColors.accent, fontWeight: FontWeight.bold)),
            onTap: () async {
              // Aguarda a criação e o retorno do ID numérico
              final newPlaylistId = await showDialog<int>(
                context: context,
                builder: (context) => const CreatePlaylistDialog(),
              );
              
              // Se o utilizador criou (não cancelou), adiciona as músicas diretamente lá
              if (newPlaylistId != null) {
                await _adicionar(newPlaylistId);
              }
            },
          ),
          
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(color: Colors.white10),
          ),
          
          // Lista das Playlists Existentes
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: APlayColors.accent))
              : _playlists.isEmpty
                ? const Center(
                    child: Text("Nenhuma playlist criada.", style: TextStyle(color: APlayColors.textSecondary))
                  )
                : ListView.builder(
                    itemCount: _playlists.length,
                    itemBuilder: (context, index) {
                      final playlist = _playlists[index];
                      return ListTile(
                        leading: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFF001D3D),
                            borderRadius: BorderRadius.circular(10),
                            image: playlist.capaPath != null
                              ? DecorationImage(
                                  image: FileImage(File(playlist.capaPath!)), 
                                  fit: BoxFit.cover
                                )
                              : null,
                          ),
                          child: playlist.capaPath == null 
                            ? const Icon(Icons.playlist_play_rounded, color: APlayColors.accent)
                            : null,
                        ),
                        title: Text(
                          playlist.nome, 
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: const Text(
                          "A-Play Coleção", 
                          style: TextStyle(color: APlayColors.textSecondary, fontSize: 12)
                        ),
                        onTap: () {
                          if (playlist.id != null) {
                            _adicionar(playlist.id!);
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}