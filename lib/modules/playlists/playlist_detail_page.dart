import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:audio_service/audio_service.dart'; 
import 'package:music_app/core/database.dart'; // Mantido apenas para a operação db.batch()
import 'package:music_app/core/data/daos/playlist_dao.dart'; // NOVO: Import do DAO
import 'package:music_app/core/theme.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/models/playlist.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/widgets/mini_player.dart'; 

class PlaylistDetailPage extends StatefulWidget {
  final Playlist playlist;
  final MyAudioHandler audioHandler;

  const PlaylistDetailPage({
    super.key,
    required this.playlist,
    required this.audioHandler,
  });

  @override
  State<PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends State<PlaylistDetailPage> {
  List<Musica> _musicas = [];
  bool _isLoading = true;
  bool _isEditMode = false;
  
  // Controles para a Capa e Atualização da Tela
  String? _currentCapaPath;
  final ImagePicker _picker = ImagePicker();
  bool _houveAlteracao = false; 

  @override
  void initState() {
    super.initState();
    _currentCapaPath = widget.playlist.capaPath; 
    _carregarMusicas();
  }

  Future<void> _carregarMusicas() async {
    if (widget.playlist.id == null) return;
    // ATUALIZADO: Usando o PlaylistDao
    final maps = await PlaylistDao.instance.getMusicasDaPlaylist(widget.playlist.id!);
    setState(() {
      _musicas = maps.map((m) => Musica.fromMap(m)).toList();
      _isLoading = false;
    });
  }

  Future<void> _atualizarOrdemNoBanco() async {
    if (widget.playlist.id == null) return;
    // Mantemos o DatabaseProvider aqui pois o batch() é uma operação direta no banco
    final db = await DatabaseProvider.instance.database;
    final batch = db.batch();

    for (int i = 0; i < _musicas.length; i++) {
      batch.update(
        'playlist_musicas',
        {'ordem': i + 1},
        where: 'playlist_id = ? AND musica_id = ?',
        whereArgs: [widget.playlist.id, _musicas[i].id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> _alterarCapa() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 85,
      );

      if (pickedFile != null && widget.playlist.id != null) {
        // ATUALIZADO: Usando o PlaylistDao
        await PlaylistDao.instance.atualizarCapaPlaylist(widget.playlist.id!, pickedFile.path);
        setState(() {
          _currentCapaPath = pickedFile.path;
          _houveAlteracao = true; 
        });
      }
    } catch (e) {
      debugPrint("Erro ao alterar capa: $e");
    }
  }

  Future<void> _excluirPlaylist() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: APlayColors.surface,
        title: const Text("Eliminar Playlist", style: TextStyle(color: Colors.white)),
        content: Text("Tem a certeza que deseja eliminar '${widget.playlist.nome}'?", style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Eliminar", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmar == true && widget.playlist.id != null) {
      // ATUALIZADO: Usando o PlaylistDao
      await PlaylistDao.instance.excluirPlaylist(widget.playlist.id!);
      if (mounted) {
        Navigator.pop(context, true); 
      }
    }
  }

  Future<void> _removerMusica(Musica musica) async {
    if (widget.playlist.id == null || musica.id == null) return;
    
    // ATUALIZADO: Usando o PlaylistDao
    await PlaylistDao.instance.removerMusicaDaPlaylist(widget.playlist.id!, musica.id!);
    _houveAlteracao = true;
    await _carregarMusicas(); 
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, _houveAlteracao);
        }
      },
      child: Scaffold(
        backgroundColor: APlayColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context, _houveAlteracao),
          ),
          actions: [
            if (_isEditMode)
              TextButton(
                onPressed: () => setState(() => _isEditMode = false),
                child: const Text("Concluído", style: TextStyle(color: APlayColors.accent, fontWeight: FontWeight.bold, fontSize: 16)),
              )
            else
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                onPressed: _excluirPlaylist,
                tooltip: "Eliminar Playlist",
              ),
          ],
        ),
        body: Stack(
          children: [
            _isLoading
                ? const Center(child: CircularProgressIndicator(color: APlayColors.accent))
                : Column(
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 20),
                      _buildActionButtons(),
                      const SizedBox(height: 10),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: APlayColors.surface.withValues(alpha: 0.3),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                          ),
                          child: _musicas.isEmpty 
                              ? _buildEmptyState() 
                              : _buildReorderableList(),
                        ),
                      ),
                    ],
                  ),
                  
            // Camada do Mini Player
            _buildFloatingMiniPlayer(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        GestureDetector(
          onTap: _isEditMode ? _alterarCapa : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: APlayColors.surface,
                  borderRadius: BorderRadius.circular(35),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 15, offset: const Offset(0, 8))
                  ],
                  image: _currentCapaPath != null
                      ? DecorationImage(image: FileImage(File(_currentCapaPath!)), fit: BoxFit.cover)
                      : null,
                ),
                child: _currentCapaPath == null
                    ? const Icon(Icons.playlist_play_rounded, color: APlayColors.accent, size: 80)
                    : null,
              ),
              if (_isEditMode)
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(35),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_rounded, color: Colors.white, size: 40),
                      SizedBox(height: 10),
                      Text("Alterar Capa", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        Text(
          widget.playlist.nome,
          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const Text("Coleção A-Play", style: TextStyle(color: APlayColors.textSecondary, fontSize: 16)),
        Text("${_musicas.length} faixas", style: const TextStyle(color: APlayColors.textSecondary, fontSize: 12)),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          IconButton(
            icon: const Icon(Icons.shuffle_rounded, color: APlayColors.accent, size: 28),
            onPressed: _musicas.isEmpty ? null : () {
              widget.audioHandler.loadPlaylist(_musicas, 0, startsInShuffle: true);
            },
          ),
          const SizedBox(width: 10),
          FloatingActionButton.small(
            heroTag: "play_playlist",
            backgroundColor: _musicas.isEmpty ? Colors.grey : Colors.white,
            onPressed: _musicas.isEmpty ? null : () {
              widget.audioHandler.loadPlaylist(_musicas, 0, startsInShuffle: false);
            },
            child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.music_off_rounded, color: APlayColors.textSecondary, size: 60),
          SizedBox(height: 16),
          Text("Esta playlist está vazia", style: TextStyle(color: Colors.white70, fontSize: 16)),
          Text("Adicione músicas a partir do ecrã principal.", style: TextStyle(color: APlayColors.textSecondary, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildReorderableList() {
    return ReorderableListView.builder(
      padding: const EdgeInsets.only(top: 15, bottom: 100, left: 10, right: 10),
      itemCount: _musicas.length,
      buildDefaultDragHandles: false,
      onReorder: (oldIndex, newIndex) {
        setState(() {
          if (newIndex > oldIndex) newIndex -= 1;
          final item = _musicas.removeAt(oldIndex);
          _musicas.insert(newIndex, item);
          _houveAlteracao = true;
        });
        _atualizarOrdemNoBanco();
      },
      itemBuilder: (context, index) {
        final musica = _musicas[index];
        
        return ListTile(
          key: ValueKey(musica.id),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          leading: SizedBox(
            width: 30,
            child: Center(
              child: Text("${index + 1}", style: const TextStyle(color: APlayColors.textSecondary, fontWeight: FontWeight.bold)),
            ),
          ),
          title: Text(musica.titulo, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(musica.artista, style: const TextStyle(color: APlayColors.textSecondary, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
          
          trailing: _isEditMode 
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 24),
                    onPressed: () => _removerMusica(musica),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.only(left: 8.0),
                      child: Icon(Icons.drag_handle_rounded, color: Colors.white54, size: 28),
                    ),
                  ),
                ],
              )
            : null,
          
          onLongPress: () {
            if (!_isEditMode) {
              setState(() => _isEditMode = true);
            }
          },
          
          onTap: () {
            if (!_isEditMode) {
              widget.audioHandler.loadPlaylist(_musicas, index, startsInShuffle: false);
            }
          },
        );
      },
    );
  }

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