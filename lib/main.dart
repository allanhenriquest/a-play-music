import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:permission_handler/permission_handler.dart'; 
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/data/services/audio_scanner.dart';
import 'package:music_app/modules/home/home_page.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/core/database.dart';
import 'package:intl/date_symbol_data_local.dart';

late MyAudioHandler _audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await initializeDateFormatting('pt_BR', null);
  await _requestPermissions();
  await DatabaseProvider.instance.database;

  AudioScanner().scanMusicas(); 

  _audioHandler = await AudioService.init(
    builder: () => MyAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.allan.aplay.channel.audio',
      androidNotificationChannelName: 'A-Play Music',
      androidStopForegroundOnPause: true,
      // CORREÇÃO: Volta para o ícone raiz do app. Se o ícone não existir, o serviço de áudio falha e a música não toca.
      androidNotificationIcon: 'mipmap/ic_launcher', 
    ),
  );

  runApp(AplayApp(audioHandler: _audioHandler));
}

Future<void> _requestPermissions() async {
  await [
    Permission.audio,
    Permission.storage,
    Permission.photos,
    Permission.notification, 
  ].request();
}

class AplayApp extends StatelessWidget {
  final MyAudioHandler audioHandler;
  const AplayApp({super.key, required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'A-Play',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: APlayColors.background,
        colorScheme: const ColorScheme.dark(
          primary: APlayColors.accent,
          surface: APlayColors.surface,
        ),
      ),
      home: HomePage(audioHandler: audioHandler),
    );
  }
}