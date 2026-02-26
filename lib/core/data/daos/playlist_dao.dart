import 'package:sqflite/sqflite.dart';
import 'package:music_app/core/database.dart';

class PlaylistDao {
  static final PlaylistDao instance = PlaylistDao._init();
  PlaylistDao._init();

  // ===========================================================================
  // CONSULTAS (READ)
  // ===========================================================================

  /// Devolve todas as playlists criadas
  Future<List<Map<String, dynamic>>> getAllPlaylists() async {
    final db = await DatabaseProvider.instance.database;
    return await db.query('playlists');
  }

  /// Busca todas as músicas de uma playlist mantendo a ordem
  Future<List<Map<String, dynamic>>> getMusicasDaPlaylist(int playlistId) async {
    final db = await DatabaseProvider.instance.database;
    return await db.rawQuery('''
      SELECT m.*, pm.ordem 
      FROM musicas m
      INNER JOIN playlist_musicas pm ON m.id = pm.musica_id
      WHERE pm.playlist_id = ?
      ORDER BY pm.ordem ASC
    ''', [playlistId]);
  }

  // ===========================================================================
  // PERSISTÊNCIA (CREATE / UPDATE / DELETE)
  // ===========================================================================

  /// Cria uma nova playlist e devolve o ID gerado
  Future<int> criarPlaylist(String nome, String? capaPath) async {
    final db = await DatabaseProvider.instance.database;
    return await db.insert('playlists', {
      'nome': nome,
      'capa_path': capaPath,
    });
  }

  /// Exclui a playlist e todas as suas relações
  Future<void> excluirPlaylist(int playlistId) async {
    final db = await DatabaseProvider.instance.database;
    await db.delete('playlists', where: 'id = ?', whereArgs: [playlistId]);
  }

  /// NOVO: Atualiza a ordem de várias músicas de uma vez usando Batch (Movido do Widget)
  Future<void> atualizarOrdemMusicas(int playlistId, List<int> musicaIds) async {
    final db = await DatabaseProvider.instance.database;
    final batch = db.batch();

    for (int i = 0; i < musicaIds.length; i++) {
      batch.update(
        'playlist_musicas',
        {'ordem': i + 1},
        where: 'playlist_id = ? AND musica_id = ?',
        whereArgs: [playlistId, musicaIds[i]],
      );
    }
    await batch.commit(noResult: true);
  }

  /// Adiciona múltiplas músicas de uma vez só a uma playlist
  Future<void> adicionarMusicasAPlaylist(int playlistId, List<int> musicaIds) async {
    final db = await DatabaseProvider.instance.database;
    var res = await db.rawQuery('SELECT MAX(ordem) as max FROM playlist_musicas WHERE playlist_id = ?', [playlistId]);
    int proximaOrdem = (res.first['max'] as int? ?? 0) + 1;
    
    final batch = db.batch();
    for (int musicaId in musicaIds) {
      batch.insert('playlist_musicas', {
        'playlist_id': playlistId,
        'musica_id': musicaId,
        'ordem': proximaOrdem++
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  /// Remove a música da playlist
  Future<void> removerMusicaDaPlaylist(int playlistId, int musicaId) async {
    final db = await DatabaseProvider.instance.database;
    await db.delete('playlist_musicas', 
      where: 'playlist_id = ? AND musica_id = ?', 
      whereArgs: [playlistId, musicaId]
    );
  }

  /// Atualiza a foto de capa de uma playlist
  Future<void> atualizarCapaPlaylist(int playlistId, String novoCapaPath) async {
    final db = await DatabaseProvider.instance.database;
    await db.update(
      'playlists',
      {'capa_path': novoCapaPath},
      where: 'id = ?',
      whereArgs: [playlistId],
    );
  }
}