import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart'; 
import 'package:music_app/core/data/daos/playlist_dao.dart'; // Import do DAO de playlists
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/widgets/music_title.dart';
import 'package:music_app/widgets/build_cover_art.dart';
import 'package:music_app/widgets/add_to_playlist_sheet.dart';
import 'package:music_app/widgets/create_playlist_dialog.dart';

class TracksView extends StatefulWidget {
  final List<Musica> musicas;
  final MyAudioHandler? audioHandler;

  const TracksView({super.key, required this.musicas, this.audioHandler});

  @override
  State<TracksView> createState() => _TracksViewState();
}

class _TracksViewState extends State<TracksView> {
  final ScrollController _scrollController = ScrollController();
  final List<String> _alphabet = "#ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("");
  final Map<String, int> _letterOffsets = {};

  bool _isSelectionMode = false;
  final Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _calculateOffsets();
  }

  @override
  void didUpdateWidget(TracksView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.musicas != widget.musicas) {
      _calculateOffsets();
    }
  }

  void _calculateOffsets() {
    _letterOffsets.clear();
    for (int i = 0; i < widget.musicas.length; i++) {
      if (widget.musicas[i].titulo.isEmpty) continue;
      String firstLetter = widget.musicas[i].titulo[0].toUpperCase();
      if (!RegExp(r'[A-Z]').hasMatch(firstLetter)) firstLetter = "#";
      if (!_letterOffsets.containsKey(firstLetter)) {
        _letterOffsets[firstLetter] = i;
      }
    }
  }

  void _scrollToLetter(String letter) {
    if (_letterOffsets.containsKey(letter)) {
      double target = _letterOffsets[letter]! * 72.0; 
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _isSelectionMode = false;
      } else {
        _selectedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: APlayColors.background,
      body: Column(
        children: [
          if (_isSelectionMode) _buildSelectionHeader(),
          
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: ListView.builder(
                    key: const PageStorageKey('tracks_list_key'),
                    controller: _scrollController,
                    itemCount: widget.musicas.length,
                    itemExtent: 72.0, 
                    padding: const EdgeInsets.only(bottom: APlaySizes.miniPlayerHeight), // Substitui 100 
                    itemBuilder: (context, index) {
                      return _buildTrackTile(widget.musicas[index], index);
                    },
                  ),
                ),
                if (widget.musicas.length > 10) _buildAlphabetBar(),
              ],
            ),
          ),
          
          if (_isSelectionMode) _buildSelectionBottomBar(),
        ],
      ),
    );
  }

  Widget _buildSelectionHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      color: APlayColors.surface,
      child: Row(
        children: [
          TextButton(
            onPressed: () => setState(() {
              _isSelectionMode = false;
              _selectedIds.clear();
            }),
            child: const Text("Cancelar", style: TextStyle(color: Colors.white70, fontSize: 16)),
          ),
          const Spacer(),
          Text(
            "${_selectedIds.length} selecionadas",
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          TextButton(
            onPressed: () {
              setState(() {
                if (_selectedIds.length == widget.musicas.length) {
                  _selectedIds.clear();
                  _isSelectionMode = false;
                } else {
                  _selectedIds.addAll(widget.musicas.map((m) => m.id!));
                }
              });
            },
            child: Text(
              _selectedIds.length == widget.musicas.length ? "Desmarcar" : "Todas",
              style: const TextStyle(color: APlayColors.accent, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionBottomBar() {
    return StreamBuilder<MediaItem?>(
      stream: widget.audioHandler?.mediaItem,
      builder: (context, snapshot) {
        final bool isMiniPlayerVisible = snapshot.hasData && snapshot.data != null;
        
        return Container(
          padding: EdgeInsets.only(
  bottom: MediaQuery.of(context).padding.bottom + 10 + (isMiniPlayerVisible ? (APlaySizes.miniPlayerHeight - 20) : 0), 
  top: 10
),
          decoration: const BoxDecoration(
            color: APlayColors.surface,
            border: Border(top: BorderSide(color: Colors.white10)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildBottomAction(
                icon: Icons.add_circle_outline,
                label: "Nova Playlist",
                onTap: () async {
                  final playlistId = await showDialog<int>(
                    context: context,
                    builder: (context) => const CreatePlaylistDialog(),
                  );
                  
                  if (playlistId != null) {
                    await PlaylistDao.instance.adicionarMusicasAPlaylist(playlistId, _selectedIds.toList());
                    
                    if (!context.mounted) return;

                    setState(() {
                      _isSelectionMode = false;
                      _selectedIds.clear();
                    });
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Playlist criada com sucesso!"), 
                        backgroundColor: APlayColors.accent
                      ),
                    );
                  }
                },
              ),
              _buildBottomAction(
                icon: Icons.playlist_add,
                label: "Adicionar à Playlist",
                onTap: () {
                  final selectedMusicas = widget.musicas.where((m) => _selectedIds.contains(m.id)).toList();
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    builder: (context) => FractionallySizedBox(
                      heightFactor: 0.6,
                      child: AddToPlaylistSheet(musicas: selectedMusicas),
                    ),
                  ).then((_) {
                    setState(() {
                      _isSelectionMode = false;
                      _selectedIds.clear();
                    });
                  });
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomAction({required IconData icon, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackTile(Musica musica, int index) {
    final bool isSelected = _selectedIds.contains(musica.id);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onLongPress: () {
        if (!_isSelectionMode) {
          setState(() {
            _isSelectionMode = true;
            _selectedIds.add(musica.id!);
          });
        }
      },
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelection(musica.id!);
        } else {
          widget.audioHandler?.loadPlaylist(widget.musicas, index);
        }
      },
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isSelectionMode)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: isSelected ? APlayColors.accent : Colors.white38,
              ),
            ),
          AplayCoverArt(mediaId: musica.mediaId, size: 52, borderRadius: 8),
        ],
      ),
      // ATUALIZADO: Agora passa o audioHandler para permitir o clique no artista
      title: MusicTitle(musica: musica, audioHandler: widget.audioHandler), 
      trailing: _isSelectionMode ? null : IconButton(
        icon: const Icon(Icons.more_vert, color: APlayColors.textSecondary, size: 20),
        onPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            isScrollControlled: true,
            builder: (context) => FractionallySizedBox(
              heightFactor: 0.6,
              child: AddToPlaylistSheet(musicas: [musica]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAlphabetBar() {
    return Container(
      width: 32,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: _alphabet.map((letter) {
          bool hasData = _letterOffsets.containsKey(letter);
          return GestureDetector(
            onTap: () => _scrollToLetter(letter),
            child: Text(
              letter,
              style: TextStyle(
                color: hasData ? APlayColors.accent : APlayColors.textSecondary.withValues(alpha: 0.3),
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}