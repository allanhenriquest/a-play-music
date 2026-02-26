import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart'; 
import 'package:palette_generator_master/palette_generator_master.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/widgets/progress_bar.dart';
import 'package:music_app/widgets/build_cover_art.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/core/data/daos/music_dao.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/widgets/add_to_playlist_sheet.dart';

class MainPlayerPage extends StatelessWidget {
  final MyAudioHandler audioHandler;

  const MainPlayerPage({super.key, required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final item = snapshot.data;
        if (item == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

        // Extraímos o ID real para garantir consistência com a notificação
        final int mediaId = item.extras?['media_id'] ?? int.tryParse(item.id) ?? 0;

        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              // Fundo Dinâmico Otimizado
              _DynamicColorBackground(mediaId: mediaId),
              
              SafeArea(
                child: Column(
                  children: [
                    _buildAppBar(context),
                    Expanded(
                      child: OrientationBuilder(
                        builder: (context, orientation) {
                          return orientation == Orientation.portrait
                              ? _buildPortraitLayout(item, mediaId)
                              : _buildLandscapeLayout(item, mediaId);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 40),
            onPressed: () => Navigator.pop(context),
          ),
          const Text("A-PLAYING", style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 3)),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white, size: 24),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitLayout(MediaItem item, int mediaId) {
    return Column(
      children: [
        const Spacer(),
        // Arte em Alta Qualidade (800px) para o Player
        AplayCoverArt(mediaId: mediaId, size: 330, borderRadius: 30, highQuality: true), 
        const SizedBox(height: 40),
        _buildTrackInfo(item),
        const Spacer(),
        _InteractionRow(item: item),
        const SizedBox(height: 10),
        _buildProgressSection(),
        _buildPlaybackControls(),
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _buildLandscapeLayout(MediaItem item, int mediaId) {
    return Row(
      children: [
        Expanded(child: Center(child: AplayCoverArt(mediaId: mediaId, size: 240, borderRadius: 25, highQuality: true))),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildTrackInfo(item),
              const SizedBox(height: 15),
              _InteractionRow(item: item),
              _buildProgressSection(),
              _buildPlaybackControls(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTrackInfo(MediaItem item) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 35),
          child: Text(
            item.title, 
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center, 
            maxLines: 1, 
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "${item.artist ?? "Desconhecido"}${item.extras?['ano'] != 0 ? ' • ${item.extras?['ano']}' : ''}", 
          style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildProgressSection() {
    return Column(
      children: [
        AplayProgressBar(audioHandler: audioHandler, isMiniPlayer: false), 
        StreamBuilder<Duration>(
          stream: AudioService.position,
          builder: (context, snapshot) {
            final position = snapshot.data ?? Duration.zero;
            final duration = audioHandler.mediaItem.value?.duration ?? Duration.zero;
            
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 45),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_formatDuration(position), style: const TextStyle(color: Colors.white38, fontSize: 12)),
                  Text(_formatDuration(duration), style: const TextStyle(color: Colors.white38, fontSize: 12)),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPlaybackControls() {
    return StreamBuilder<PlaybackState>(
      stream: audioHandler.playbackState,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final playing = state?.playing ?? false;
        final shuffleMode = state?.shuffleMode ?? AudioServiceShuffleMode.none;
        final repeatMode = state?.repeatMode ?? AudioServiceRepeatMode.none;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: Icon(Icons.shuffle_rounded, 
                color: shuffleMode == AudioServiceShuffleMode.all ? APlayColors.accent : Colors.white24, 
                size: 24),
              onPressed: () => audioHandler.setShuffleMode(
                shuffleMode == AudioServiceShuffleMode.none ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none
              ),
            ),
            IconButton(
              icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 55), 
              onPressed: audioHandler.skipToPrevious,
            ),
            GestureDetector(
              onTap: () => playing ? audioHandler.pause() : audioHandler.play(),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.black, size: 45),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 55), 
              onPressed: audioHandler.skipToNext,
            ),
            IconButton(
              icon: Icon(
                repeatMode == AudioServiceRepeatMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded, 
                color: repeatMode != AudioServiceRepeatMode.none ? APlayColors.accent : Colors.white24, 
                size: 24
              ),
              onPressed: () {
                final nextMode = repeatMode == AudioServiceRepeatMode.none
                    ? AudioServiceRepeatMode.all
                    : repeatMode == AudioServiceRepeatMode.all
                        ? AudioServiceRepeatMode.one
                        : AudioServiceRepeatMode.none;
                audioHandler.setRepeatMode(nextMode);
              },
            ),
          ],
        );
      },
    );
  }

  String _formatDuration(Duration d) => "${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}";
}

// ===========================================================================
// BACKGROUND OTIMIZADO (SEM SOBRECARGA EM BIBLIOTECAS GRANDES)
// ===========================================================================

class _DynamicColorBackground extends StatefulWidget {
  final int mediaId;
  const _DynamicColorBackground({required this.mediaId});

  @override
  State<_DynamicColorBackground> createState() => _DynamicColorBackgroundState();
}

class _DynamicColorBackgroundState extends State<_DynamicColorBackground> {
  List<dynamic> _paletaOtimizada = [];

  @override
  void initState() {
    super.initState();
    _extrairCoresLeves();
  }

  @override
  void didUpdateWidget(_DynamicColorBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaId != widget.mediaId) _extrairCoresLeves();
  }

  /// OTIMIZAÇÃO: Busca apenas miniatura de 100px para extrair cores
  Future<void> _extrairCoresLeves() async {
    try {
      final artwork = await OnAudioQuery().queryArtwork(widget.mediaId, ArtworkType.AUDIO, size: 100);
      if (artwork != null) {
        final palette = await PaletteGeneratorMaster.fromImageProvider(
          MemoryImage(artwork), 
          maximumColorCount: 10 // Menos cores = mais rápido
        );
        
        if (mounted) {
          setState(() {
            var sorted = palette.paletteColors.toList();
            sorted.sort((a, b) => b.population.compareTo(a.population));
            _paletaOtimizada = sorted;
          });
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 1000),
      child: _FundoProporcionalAnimado(
        key: ValueKey(widget.mediaId), 
        paleta: _paletaOtimizada
      ),
    );
  }
}

class _FundoProporcionalAnimado extends StatefulWidget {
  final List<dynamic> paleta;
  const _FundoProporcionalAnimado({super.key, required this.paleta});

  @override
  State<_FundoProporcionalAnimado> createState() => _FundoProporcionalAnimadoState();
}

class _FundoProporcionalAnimadoState extends State<_FundoProporcionalAnimado> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.paleta.isEmpty) return Container(color: APlayColors.background);

    // CORREÇÃO: Usando 'num' para suportar qualquer tipo de número do SQLite
    final num totalPopulation = widget.paleta.fold<num>(0, (prev, element) => prev + (element.population ?? 0));

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          children: [
            Container(color: (widget.paleta.first.color as Color).withValues(alpha: 0.15)),
            
            // CORREÇÃO: .take(5).toList() resolve erro de Iterable
            ...widget.paleta.take(5).toList().asMap().entries.map((entry) {
              final int idx = entry.key;
              final dynamic pColor = entry.value;
              final double ratio = totalPopulation > 0 ? pColor.population / totalPopulation : 0.2;

              return _NuvemSonora(
                color: pColor.color,
                size: 450 + (500 * ratio),
                alignment: Alignment(
                  math.cos(_controller.value * 2 * math.pi * (1 - (idx * 0.15))) * (0.5 + ratio),
                  math.sin(_controller.value * 2 * math.pi * (0.7 + (idx * 0.1))) * (0.4 + ratio),
                ),
              );
            }),

            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withValues(alpha: 0.3), Colors.black.withValues(alpha: 0.8)],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _NuvemSonora extends StatelessWidget {
  final Color color;
  final double size;
  final Alignment alignment;

  const _NuvemSonora({required this.color, required this.size, required this.alignment});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.2), 
        ),
      ),
    );
  }
}

class _InteractionRow extends StatefulWidget {
  final MediaItem item;
  const _InteractionRow({required this.item});

  @override
  State<_InteractionRow> createState() => _InteractionRowState();
}

class _InteractionRowState extends State<_InteractionRow> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 50),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.playlist_add_rounded, color: Colors.white70, size: 28),
            onPressed: () {
              final musica = Musica(
                id: int.parse(widget.item.id),
                mediaId: widget.item.extras?['media_id'] ?? 0,
                path: widget.item.extras?['path'] ?? "",
                titulo: widget.item.title,
                artista: widget.item.artist ?? "Desconhecido",
                album: widget.item.album ?? "Desconhecido",
                duracao: widget.item.duration?.inMilliseconds ?? 0,
                ano: widget.item.extras?['ano'] ?? 0,
                track: widget.item.extras?['track'] ?? 0,
              );
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                isScrollControlled: true,
                builder: (context) => FractionallySizedBox(heightFactor: 0.6, child: AddToPlaylistSheet(musicas: [musica])),
              );
            },
          ),
          
          FutureBuilder<Map<String, dynamic>?>(
            future: MusicDao.instance.getMusicaPorId(int.parse(widget.item.id)),
            builder: (context, snapshot) {
              final bool isFavorito = snapshot.data?['is_favorito'] == 1;
              return IconButton(
                icon: Icon(isFavorito ? Icons.favorite_rounded : Icons.favorite_border_rounded, 
                  color: isFavorito ? Colors.redAccent : Colors.white70, size: 30),
                onPressed: () async {
                  await MusicDao.instance.toggleFavorito(int.parse(widget.item.id), !isFavorito);
                  setState(() {});
                },
              );
            },
          ),
        ],
      ),
    );
  }
}