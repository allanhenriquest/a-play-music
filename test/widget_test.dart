import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:audiotags/audiotags.dart'; // Necessário para ler a arte real
import 'package:music_app/data/models/music.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/widgets/music_title.dart';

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

  @override
  void initState() {
    super.initState();
    _calculateOffsets();
  }

  void _calculateOffsets() {
    // Ordenação alfabética para o funcionamento da barra lateral
    widget.musicas.sort((a, b) => a.titulo.toUpperCase().compareTo(b.titulo.toUpperCase()));
    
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: APlayColors.background,
      body: Row(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              itemCount: widget.musicas.length,
              itemExtent: 72.0, // Altura fixa para precisão do scroll
              itemBuilder: (context, index) {
                final musica = widget.musicas[index];
                return _buildTrackTile(musica, index);
              },
            ),
          ),
          _buildAlphabetBar(),
        ],
      ),
    );
  }

  Widget _buildTrackTile(Musica musica, int index) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 52,
          height: 52,
          color: APlayColors.surface,
          child: FutureBuilder<Tag?>(
            // Lê os metadados do arquivo em tempo real
            future: AudioTags.read(musica.path),
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data?.pictures != null && snapshot.data!.pictures.isNotEmpty) {
                Uint8List bytes = snapshot.data!.pictures.first.bytes;
                return Image.memory(bytes, fit: BoxFit.cover);
              }
              // Caso não haja capa, exibe o ícone padrão do A-Play
              return const Icon(Icons.music_note, color: APlayColors.accent, size: 28);
            },
          ),
        ),
      ),
      title: MusicTitle(musica: musica), //
      trailing: const Icon(Icons.more_vert, color: APlayColors.textSecondary, size: 20),
      onTap: () => widget.audioHandler?.loadPlaylist(widget.musicas, index), //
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