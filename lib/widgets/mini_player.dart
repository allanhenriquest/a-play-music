import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:marquee/marquee.dart'; 
import 'package:music_app/core/theme.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/modules/player/main_player.dart';
import 'package:music_app/widgets/build_cover_art.dart';

class MiniPlayer extends StatefulWidget {
  final MyAudioHandler? audioHandler;

  const MiniPlayer({super.key, this.audioHandler});

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.audioHandler == null) return const SizedBox.shrink();

    return StreamBuilder<MediaItem?>(
      stream: widget.audioHandler!.mediaItem,
      builder: (context, snapshot) {
        final item = snapshot.data;
        if (item == null) return const SizedBox.shrink();

        // Extrai o media_id dos extras do MediaItem
        final int mediaId = item.extras?['media_id'] ?? 0;

        return StreamBuilder<PlaybackState>(
          stream: widget.audioHandler!.playbackState,
          builder: (context, playbackSnapshot) {
            final playing = playbackSnapshot.data?.playing ?? false;
            if (playing) {
              _rotationController.repeat();
            } else {
              _rotationController.stop();
            }

            return GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MainPlayerPage(audioHandler: widget.audioHandler!),
                  ),
                );
              },
              child: Container(
                height: 80,
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: APlayColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    Hero(
                      tag: 'album_art',
                      child: RotationTransition(
                        turns: _rotationController,
                        child: ClipOval(
                          child: AplayCoverArt(
                            // Agora utiliza o ID real do MediaStore
                            mediaId: mediaId, 
                            size: 55,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _buildAnimatedInfo(item.title, item.artist ?? "Desconhecido"),
                    ),
                    _buildControls(playing),
                    const SizedBox(width: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAnimatedInfo(String title, String artist) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 22,
          child: title.length > 20 
            ? Marquee(
                text: title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                scrollAxis: Axis.horizontal,
                crossAxisAlignment: CrossAxisAlignment.start,
                blankSpace: 50.0,
                velocity: 30.0,
                pauseAfterRound: const Duration(seconds: 2),
                accelerationDuration: const Duration(seconds: 1),
                accelerationCurve: Curves.linear,
              )
            : Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                maxLines: 1,
              ),
        ),
        Text(
          artist,
          style: const TextStyle(color: APlayColors.textSecondary, fontSize: 12),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildControls(bool playing) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 32),
          onPressed: () => playing ? widget.audioHandler!.pause() : widget.audioHandler!.play(),
        ),
        IconButton(
          icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 32),
          onPressed: () => widget.audioHandler!.skipToNext(),
        ),
      ],
    );
  }
}