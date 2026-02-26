import 'dart:developer'; // Para imprimir os erros de forma clara
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/core/data/daos/stats_dao.dart';

class MyAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  String? _lastTrackId;
  
  bool _playRegistrado = false; 
  int _tempoOuvidoMs = 0;
  int _ultimaPosicaoMs = 0;
  int _thresholdMs = 0; 

  MyAudioHandler() {
    _init();
  }

  void _init() {
    _player.playbackEventStream.map(_transformEvent).pipe(playbackState);

    _player.currentIndexStream.listen((index) {
      if (index != null && queue.value.isNotEmpty && index < queue.value.length) {
        final currentItem = queue.value[index];
        mediaItem.add(currentItem);
        
        if (_lastTrackId != currentItem.id) {
          _lastTrackId = currentItem.id;
          _playRegistrado = false; 
          _tempoOuvidoMs = 0; 
          _ultimaPosicaoMs = 0; 
          _thresholdMs = 0; 
        }
      }
    });

    _player.durationStream.listen((duration) {
      if (duration != null && duration.inMilliseconds > 0) {
        _thresholdMs = (duration.inMilliseconds * 0.7).toInt();
      }
    });

    _player.positionStream.listen((position) {
      if (_playRegistrado || _thresholdMs == 0) return; 

      int atualMs = position.inMilliseconds;
      int diff = atualMs - _ultimaPosicaoMs;
      
      if (diff > 0 && diff < 1500 && _player.playing) {
        _tempoOuvidoMs += diff;
      }
      
      _ultimaPosicaoMs = atualMs;

      if (_tempoOuvidoMs >= _thresholdMs) {
        _playRegistrado = true; 
        
        final musicaId = int.tryParse(_lastTrackId ?? "");
        if (musicaId != null) {
          StatsDao.instance.registrarPlay(musicaId);
        }
      }
    });

    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) skipToNext();
    });
  }

  Future<void> loadPlaylist(List<Musica> musicas, int initialIndex, {bool startsInShuffle = false}) async {
    try {
      if (musicas.isEmpty) return;

      final items = musicas.map((m) => MediaItem(
        id: m.id.toString(),
        album: m.album,
        title: m.titulo,
        artist: m.artista,
        duration: Duration(milliseconds: m.duracao),
        artUri: Uri.parse('content://media/external/audio/media/${m.mediaId}/albumart'),
        extras: {
          'path': m.path, 
          'media_id': m.mediaId,
          'ano': m.ano, 
          'track': m.track,
          'dominant_color': m.dominantColor,
        },
      )).toList();

      queue.add(items);
      
      final sources = items.map((item) => AudioSource.file(
        item.extras!['path'],
        tag: item, 
      )).toList();

      _playRegistrado = false;
      _tempoOuvidoMs = 0;
      _ultimaPosicaoMs = 0;
      _thresholdMs = 0;
      
      await _player.setAudioSources(sources, initialIndex: initialIndex);
      await setShuffleMode(startsInShuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none);
      
      await play(); // Utiliza o método play interno com tratamento de erros
      
    } catch (e) {
      log("Erro crítico ao carregar playlist: $e", name: "A-Play Audio");
    }
  }

  @override 
  Future<void> play() async {
    try {
      await _player.play();
    } catch (e) {
      log("Erro ao tentar reproduzir: $e", name: "A-Play Audio");
    }
  }
  
  @override Future<void> pause() => _player.pause();
  @override Future<void> seek(Duration position) => _player.seek(position);
  @override Future<void> skipToNext() => _player.seekToNext();
  @override Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    switch (repeatMode) {
      case AudioServiceRepeatMode.none: await _player.setLoopMode(LoopMode.off); break;
      case AudioServiceRepeatMode.one: await _player.setLoopMode(LoopMode.one); break;
      case AudioServiceRepeatMode.all: await _player.setLoopMode(LoopMode.all); break;
      default: break;
    }
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    try {
      final bool isEnabled = shuffleMode == AudioServiceShuffleMode.all;
      if (isEnabled) await _player.shuffle(); 
      await _player.setShuffleModeEnabled(isEnabled);
    } catch (e) {
      log("Erro no modo aleatório: $e", name: "A-Play Audio");
    }
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
        MediaControl.skipToNext,
      ],
      systemActions: const {MediaAction.seek},
      androidCompactActionIndices: const [0, 1, 3],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex,
      shuffleMode: _player.shuffleModeEnabled ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
      repeatMode: const {
        LoopMode.off: AudioServiceRepeatMode.none,
        LoopMode.one: AudioServiceRepeatMode.one,
        LoopMode.all: AudioServiceRepeatMode.all,
      }[_player.loopMode]!,
    );
  }
}