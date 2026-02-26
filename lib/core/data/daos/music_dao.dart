import 'package:music_app/core/database.dart'; 

enum MusicSortOrder { 
  tituloAsc, tituloDesc, 
  artistaAsc, artistaDesc, 
  albumAsc, albumDesc, 
  lancamentoRecente, lancamentoAntigo, 
  maisOuvidas,
  track,
  recente, 
  antigo,
  ordemPlaylist 
}

class MusicDao {
  static final MusicDao instance = MusicDao._init();
  MusicDao._init();

  // ===========================================================================
  // SINCRONIZAÇÃO E MANUTENÇÃO (UPSERT / DELETE)
  // ===========================================================================

  /// Insere uma nova música ou atualiza os metadados de uma existente sem apagar favoritos
  Future<int> inserirOuAtualizarMusica(Map<String, dynamic> musicaMap) async {
    final db = await DatabaseProvider.instance.database;
    final String path = musicaMap['path'];

    final List<Map<String, dynamic>> existente = await db.query(
      'musicas',
      where: 'path = ?',
      whereArgs: [path],
    );

    if (existente.isNotEmpty) {
      final int idOriginal = existente.first['id'];
      final Map<String, dynamic> updateData = Map.from(musicaMap);
      updateData.remove('is_favorito'); // Preserva a escolha do utilizador

      await db.update('musicas', updateData, where: 'id = ?', whereArgs: [idOriginal]);
      return idOriginal;
    } else {
      return await db.insert('musicas', musicaMap);
    }
  }

  /// Elimina todos os dados da biblioteca e histórico (Movido do Widget de Teste)
  Future<void> limparBiblioteca() async {
    final db = await DatabaseProvider.instance.database;
    await db.delete('logs_reproducao');
    await db.delete('musicas');
  }

  // ===========================================================================
  // CONSULTAS DE MÚSICAS (READ)
  // ===========================================================================

  Future<Map<String, dynamic>?> getMusicaPorId(int id) async {
    final db = await DatabaseProvider.instance.database;
    final results = await db.query('musicas', where: 'id = ?', whereArgs: [id]);
    return results.isNotEmpty ? results.first : null;
  }

  /// Consulta genérica de músicas com suporte a busca e ordenação
  Future<List<Map<String, dynamic>>> getMusicasFiltradas({
    String busca = "",
    MusicSortOrder ordem = MusicSortOrder.tituloAsc,
    bool apenasFavoritos = false, // NOVO: Permite filtrar curtidas diretamente no SQL
  }) async {
    final db = await DatabaseProvider.instance.database;
    List<String> conditions = [];
    List<dynamic> args = [];

    if (busca.isNotEmpty) {
      conditions.add('(titulo LIKE ? OR artista LIKE ? OR album LIKE ?)');
      args.addAll(['%$busca%', '%$busca%', '%$busca%']);
    }

    if (apenasFavoritos) {
      conditions.add('is_favorito = 1');
    }

    String? whereClause = conditions.isEmpty ? null : conditions.join(' AND ');

    String orderBy;
    switch (ordem) {
      case MusicSortOrder.tituloAsc: orderBy = 'titulo ASC'; break;
      case MusicSortOrder.tituloDesc: orderBy = 'titulo DESC'; break;
      case MusicSortOrder.artistaAsc: orderBy = 'artista ASC'; break;
      case MusicSortOrder.artistaDesc: orderBy = 'artista DESC'; break;
      case MusicSortOrder.albumAsc: orderBy = 'album ASC'; break;
      case MusicSortOrder.albumDesc: orderBy = 'album DESC'; break;
      case MusicSortOrder.lancamentoRecente: orderBy = 'ano DESC, titulo ASC'; break;
      case MusicSortOrder.lancamentoAntigo: orderBy = 'ano ASC, titulo ASC'; break;
      case MusicSortOrder.maisOuvidas:
        orderBy = '(SELECT COUNT(*) FROM logs_reproducao WHERE musica_id = musicas.id) DESC';
        break;
      case MusicSortOrder.track: orderBy = 'track ASC, titulo ASC'; break;
      default: orderBy = 'titulo ASC';
    }

    return await db.query('musicas', where: whereClause, whereArgs: args, orderBy: orderBy);
  }

  // ===========================================================================
  // ÁLBUNS E FAVORITOS
  // ===========================================================================

  /// Devolve a lista de álbuns processada
  Future<List<Map<String, dynamic>>> getAlbums({
    String busca = "", 
    MusicSortOrder ordem = MusicSortOrder.tituloAsc 
  }) async {
    final db = await DatabaseProvider.instance.database;
    String filter = busca.isNotEmpty ? "WHERE album LIKE '%$busca%' OR artista LIKE '%$busca%'" : "";
    
    String orderBy;
    switch (ordem) {
      case MusicSortOrder.lancamentoRecente: orderBy = "MAX(ano) DESC, album ASC"; break;
      case MusicSortOrder.lancamentoAntigo: orderBy = "MAX(ano) ASC, album ASC"; break;
      case MusicSortOrder.artistaAsc: orderBy = "artista ASC, album ASC"; break;
      case MusicSortOrder.artistaDesc: orderBy = "artista DESC, album DESC"; break;
      case MusicSortOrder.albumAsc: orderBy = "album ASC"; break;
      case MusicSortOrder.albumDesc: orderBy = "album DESC"; break;
      default: orderBy = "album ASC"; break;
    }

    return await db.rawQuery('''
      SELECT album, artista, path, media_id, MAX(ano) as ano_lancamento, COUNT(*) as total_faixas 
      FROM musicas 
      $filter
      GROUP BY album 
      ORDER BY $orderBy
    ''');
  }

  Future<List<Map<String, dynamic>>> getMusicasPorAlbum(String albumNome) async {
    final db = await DatabaseProvider.instance.database;
    return await db.query('musicas', 
      where: 'album = ?', 
      whereArgs: [albumNome], 
      orderBy: 'track ASC, titulo ASC'
    );
  }

  Future<List<Map<String, dynamic>>> getFavoritosRecentes() async {
    final db = await DatabaseProvider.instance.database;
    return await db.query('musicas', where: 'is_favorito = ?', whereArgs: [1], orderBy: 'id DESC', limit: 50);
  }

  Future<void> toggleFavorito(int id, bool estado) async {
    final db = await DatabaseProvider.instance.database;
    await db.update('musicas', {'is_favorito': estado ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }
}