import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_app/data/services/audio_handler.dart';

class AplayProgressBar extends StatefulWidget {
  final MyAudioHandler? audioHandler;
  final bool isMiniPlayer;

  const AplayProgressBar({super.key, required this.audioHandler, this.isMiniPlayer = true});

  @override
  State<AplayProgressBar> createState() => _AplayProgressBarState();
}

class _AplayProgressBarState extends State<AplayProgressBar> {
  double? _draggingValue;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MediaItem?>(
      stream: widget.audioHandler?.mediaItem,
      builder: (context, mediaSnapshot) {
        // Pega a duração do banco de dados (que agora foi lida pelo scanner)
        final total = mediaSnapshot.data?.duration ?? Duration.zero;

        return StreamBuilder<Duration>(
          stream: AudioService.position,
          builder: (context, snapshot) {
            final position = snapshot.data ?? Duration.zero;
            
            if (widget.isMiniPlayer) {
              double progress = total.inMilliseconds > 0 ? position.inMilliseconds / total.inMilliseconds : 0.0;
              return LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                backgroundColor: Colors.white10,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blueAccent),
                minHeight: 2.5,
              );
            }

            return Slider(
              activeColor: Colors.blueAccent,
              inactiveColor: Colors.white24,
              value: _draggingValue ?? position.inMilliseconds.toDouble().clamp(0.0, total.inMilliseconds.toDouble() > 0 ? total.inMilliseconds.toDouble() : 1.0),
              max: total.inMilliseconds.toDouble() > 0 ? total.inMilliseconds.toDouble() : 1.0,
              onChanged: (value) {
                setState(() => _draggingValue = value);
              },
              onChangeEnd: (value) {
                widget.audioHandler?.seek(Duration(milliseconds: value.toInt()));
                setState(() => _draggingValue = null);
              },
            );
          },
        );
      },
    );
  }
}