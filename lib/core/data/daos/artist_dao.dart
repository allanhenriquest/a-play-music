import 'package:music_app/core/database.dart';

class ArtistDao {
  static final ArtistDao instance = ArtistDao._init();
  ArtistDao._init();

  /// Busca todos os artistas cadastrados para a nova aba "Artistas"
  Future<List<Map<String, dynamic>>> getAllArtistas() async {
    final db = await DatabaseProvider.instance.database;
    return await db.query('artistas', orderBy: 'nome ASC');
  }

  /// Insere ou atualiza os dados do artista (Sintaxe corrigida e suporte a fotoUrl)
  Future<void> upsertArtista(String nome, {String? bio, String? fotoLocal, String? fotoUrl}) async {
    final db = await DatabaseProvider.instance.database;
    final existente = await db.query('artistas', where: 'nome = ?', whereArgs: [nome]);

    // CORREÇÃO: Removidos os marcadores '?' que causavam erro e adicionado 'foto_url'
    final dados = {
      'nome': nome,
      'bio': bio,
      'foto_path': fotoLocal,
      'foto_url': fotoUrl,
      'ultima_atualizacao': DateTime.now().toIso8601String(),
    };

    if (existente.isNotEmpty) {
      await db.update('artistas', dados, where: 'nome = ?', whereArgs: [nome]);
    } else {
      await db.insert('artistas', dados);
    }
  }

  Future<Map<String, dynamic>?> getMetadadosArtista(String nome) async {
    final db = await DatabaseProvider.instance.database;
    final res = await db.query('artistas', where: 'nome = ?', whereArgs: [nome]);
    return res.isNotEmpty ? res.first : null;
  }

  Future<List<Map<String, dynamic>>> getMusicasDoArtista(String nomeArtista) async {
    final db = await DatabaseProvider.instance.database;
    return await db.query(
      'musicas', 
      where: 'artista LIKE ?', 
      whereArgs: ['%$nomeArtista%'],
      orderBy: 'ano DESC, titulo ASC'
    );
  }

  Future<List<Map<String, dynamic>>> getAlbumsDoArtista(String nomeArtista) async {
    final db = await DatabaseProvider.instance.database;
    return await db.rawQuery('''
      SELECT album, media_id, MAX(ano) as ano, COUNT(*) as total_faixas 
      FROM musicas 
      WHERE artista LIKE ? 
      GROUP BY album 
      ORDER BY ano DESC
    ''', ['%$nomeArtista%']);
  }
}