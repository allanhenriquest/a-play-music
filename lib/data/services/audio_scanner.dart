import 'dart:developer';
import 'package:on_audio_query_pluse/on_audio_query.dart'; 
import 'package:music_app/core/database.dart';
import 'package:sqflite/sqflite.dart';

class AudioScanner {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final RegExp _separador = RegExp(r'[;]|\s/\s|\sfeat\.?\s|\sft\.?\s', caseSensitive: false);

  Future<void> scanMusicas() async {
    try {
      log('Scanner: Iniciando varredura segura...');
      
      bool hasPermission = await _audioQuery.permissionsStatus();
      if (!hasPermission) hasPermission = await _audioQuery.permissionsRequest();

      if (hasPermission) {
        List<SongModel> songs = await _audioQuery.querySongs(
          uriType: UriType.EXTERNAL,
          ignoreCase: true,
        );

        final db = await DatabaseProvider.instance.database;
        
        // 1. Busca as músicas existentes no banco para preservar os IDs reais
        final List<Map<String, dynamic>> existentes = await db.query('musicas', columns: ['id', 'path']);
        
        // Mapeia o Caminho do arquivo (Path) para o seu ID no banco
        final Map<String, int> mapaExistentes = {};
        for (var item in existentes) {
          final p = item['path'];
          final id = item['id'];
          if (p != null && id != null) {
            mapaExistentes[p.toString()] = id as int;
          }
        }

        final batch = db.batch();
        final Set<String> artistasVistos = {};

        for (var song in songs) {
          final int duracao = song.duration ?? 0;
          if (duracao < 5000) continue;

          // CORREÇÃO: Removido o '?' pois song.data é non-nullable nesta versão
          final String pathStr = song.data;
          if (pathStr.isEmpty) continue;

          // Extração segura do ano
          int anoExtraido = 0;
          try {
            final dynamic yearData = song.getMap['year'];
            if (yearData != null) {
              String yearStr = yearData.toString();
              if (yearStr.length >= 4) {
                int? parsed = int.tryParse(yearStr.substring(0, 4));
                if (parsed != null && parsed > 1800 && parsed < 2100) anoExtraido = parsed;
              }
            }
          } catch (_) {}

          final dadosMusica = {
            'media_id': song.id, 
            'path': pathStr,
            'titulo': song.title,
            'artista': song.artist ?? "Artista Desconhecido",
            'album': song.album ?? "Álbum Desconhecido",
            'duracao': duracao, 
            'track': song.track ?? 0, 
            'ano': anoExtraido, 
          };

          if (mapaExistentes.containsKey(pathStr)) {
            // 2. ATUALIZAÇÃO SEGURA: Mantém o ID, os favoritos e as playlists a funcionar!
            batch.update(
              'musicas', 
              dadosMusica, 
              where: 'id = ?', 
              whereArgs: [mapaExistentes[pathStr]]
            );
          } else {
            // Insere apenas se for uma música totalmente nova
            batch.insert('musicas', dadosMusica);
          }

          // Processa artistas para a aba de artistas
          final String rawArtist = song.artist ?? "Artista Desconhecido";
          final List<String> nomes = rawArtist.split(_separador)
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty).toList();

          for (final nome in nomes) {
            if (!artistasVistos.contains(nome)) {
              batch.insert('artistas', {
                'nome': nome,
                'ultima_atualizacao': DateTime.now().toIso8601String(),
              }, conflictAlgorithm: ConflictAlgorithm.ignore);
              artistasVistos.add(nome);
            }
          }
        }

        await batch.commit(noResult: true);
        log('Scanner: Sincronização finalizada com segurança!');
      }
    } catch (e) {
      log('Erro no scanner: $e');
    }
  }
}