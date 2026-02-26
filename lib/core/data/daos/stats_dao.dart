import 'package:music_app/core/database.dart'; 

class StatsDao {
  static final StatsDao instance = StatsDao._init();
  StatsDao._init();

  final RegExp _separadorArtistas = RegExp(
    r'[;]|\s/\s|\sfeat\.?\s|\sft\.?\s', 
    caseSensitive: false
  );

  // ===========================================================================
  // REGISTO DE TELEMETRIA
  // ===========================================================================

  Future<void> registrarPlay(int musicaId) async {
    final db = await DatabaseProvider.instance.database;
    await db.insert('logs_reproducao', {
      'musica_id': musicaId,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  // ===========================================================================
  // LÓGICA DE FILTRAGEM E COMPARAÇÃO (ESTILO SPOTIFY)
  // ===========================================================================

  /// Gera o resumo para a "Cápsula Sonora" com comparação entre meses
  Future<Map<String, dynamic>> getResumoMensal(int mes, int ano) async {
    final db = await DatabaseProvider.instance.database;
    String filtroAtual = "$ano-${mes.toString().padLeft(2, '0')}-%";
    
    // Cálculo do mês anterior para comparação
    DateTime dataAnterior = DateTime(ano, mes - 1);
    String filtroAnterior = "${dataAnterior.year}-${dataAnterior.month.toString().padLeft(2, '0')}-%";

    // 1. Minutos Totais
    var tempo = await db.rawQuery(
      'SELECT SUM(m.duracao) as total FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id WHERE l.timestamp LIKE ?', 
      [filtroAtual]
    );
    int minutos = ((tempo.first['total'] as int? ?? 0) / 1000 / 60).floor();

    // 2. Contagem de Artistas Únicos (Mês Atual vs Anterior)
    var artAtual = await db.rawQuery(
      'SELECT COUNT(DISTINCT m.artista) as qtd FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id WHERE l.timestamp LIKE ?', 
      [filtroAtual]
    );
    var artAnt = await db.rawQuery(
      'SELECT COUNT(DISTINCT m.artista) as qtd FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id WHERE l.timestamp LIKE ?', 
      [filtroAnterior]
    );

    // 3. Contagem de Músicas Únicas (Mês Atual vs Anterior)
    var musAtual = await db.rawQuery('SELECT COUNT(DISTINCT musica_id) as qtd FROM logs_reproducao WHERE timestamp LIKE ?', [filtroAtual]);
    var musAnt = await db.rawQuery('SELECT COUNT(DISTINCT musica_id) as qtd FROM logs_reproducao WHERE timestamp LIKE ?', [filtroAnterior]);

    return {
      'minutos': minutos,
      'artistas_qtd': artAtual.first['qtd'] ?? 0,
      'artistas_anterior': artAnt.first['qtd'] ?? 0,
      'musicas_qtd': musAtual.first['qtd'] ?? 0,
      'musicas_anterior': musAnt.first['qtd'] ?? 0,
    };
  }

  /// Processa a lista de reproduções para atribuir créditos principais
  List<Map<String, dynamic>> _processarRankingArtistas(
    List<Map<String, dynamic>> rows, {
    bool apenasPrincipais = true,
  }) {
    final Map<String, int> contagem = {};

    for (var row in rows) {
      final String artistaBruto = row['artista'] ?? "Desconhecido";
      final int plays = row['plays'] as int;

      final List<String> artistas = artistaBruto
          .split(_separadorArtistas)
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      if (artistas.isEmpty) continue;

      if (apenasPrincipais) {
        final String principal = artistas.first;
        contagem[principal] = (contagem[principal] ?? 0) + plays;
      } else {
        for (var artista in artistas) {
          contagem[artista] = (contagem[artista] ?? 0) + plays;
        }
      }
    }

    var lista = contagem.entries.map((e) => {'artista': e.key, 'plays': e.value}).toList();
    lista.sort((a, b) => (b['plays'] as int).compareTo(a['plays'] as int));
    return lista;
  }

  // ===========================================================================
  // CONSULTAS DE ESTATÍSTICAS E HISTÓRICO
  // ===========================================================================

  Future<List<Map<String, dynamic>>> getMesesDisponiveis() async {
    final db = await DatabaseProvider.instance.database;
    return await db.rawQuery('''
      SELECT DISTINCT 
        strftime('%m', timestamp) as mes, 
        strftime('%Y', timestamp) as ano 
      FROM logs_reproducao 
      ORDER BY ano DESC, mes DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> getMaisOuvidasGeral() async {
    final db = await DatabaseProvider.instance.database;
    return await db.rawQuery('''
      SELECT m.*, COUNT(l.id) as plays
      FROM musicas m
      JOIN logs_reproducao l ON m.id = l.musica_id
      GROUP BY m.id ORDER BY plays DESC LIMIT 100
    ''');
  }

  Future<Map<String, dynamic>> getMaquinaDoTempo(int mes, int ano) async {
    final db = await DatabaseProvider.instance.database;
    String dataFiltro = "$ano-${mes.toString().padLeft(2, '0')}-%";
    
    var musicas = await db.rawQuery('''
      SELECT m.*, COUNT(l.id) as plays 
      FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id 
      WHERE l.timestamp LIKE ? GROUP BY m.id ORDER BY plays DESC LIMIT 5
    ''', [dataFiltro]);
    
    var artistasBrutos = await db.rawQuery('''
      SELECT artista, COUNT(l.id) as plays 
      FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id 
      WHERE l.timestamp LIKE ? GROUP BY artista
    ''', [dataFiltro]);

    final artistasProcessados = _processarRankingArtistas(artistasBrutos, apenasPrincipais: true);
    
    return {
      'musicas': musicas, 
      'artistas': artistasProcessados.take(5).toList()
    };
  }

  Future<List<Map<String, dynamic>>> getDadosRecibo(int mes, int ano) async {
    final db = await DatabaseProvider.instance.database;
    String dataFiltro = "$ano-${mes.toString().padLeft(2, '0')}-%";
    
    return await db.rawQuery('''
      SELECT m.titulo, m.artista, COUNT(l.id) as plays 
      FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id 
      WHERE l.timestamp LIKE ? GROUP BY m.id ORDER BY plays DESC LIMIT 10
    ''', [dataFiltro]);
  }

  Future<Map<String, dynamic>> getWrappedAnual(int ano) async {
    final db = await DatabaseProvider.instance.database;
    String anoFiltro = "$ano-%";
    
    var musicasRows = await db.rawQuery('''
      SELECT m.artista, COUNT(l.id) as plays 
      FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id 
      WHERE l.timestamp LIKE ? GROUP BY m.artista
    ''', [anoFiltro]);

    final topArtistasPrincipais = _processarRankingArtistas(musicasRows, apenasPrincipais: true);

    var musicasTop = await db.rawQuery('''
      SELECT m.titulo, COUNT(l.id) as plays 
      FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id 
      WHERE l.timestamp LIKE ? GROUP BY m.id ORDER BY plays DESC LIMIT 5
    ''', [anoFiltro]);
    
    var ritmos = await db.rawQuery('''
      SELECT m.genero, COUNT(l.id) as plays 
      FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id 
      WHERE l.timestamp LIKE ? AND m.genero IS NOT NULL GROUP BY m.genero ORDER BY plays DESC LIMIT 5
    ''', [anoFiltro]);
    
    var topAlbums = await db.rawQuery('''
      SELECT m.album, m.artista, COUNT(l.id) as plays 
      FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id 
      WHERE l.timestamp LIKE ? AND m.album IS NOT NULL GROUP BY m.album ORDER BY plays DESC LIMIT 5
    ''', [anoFiltro]);
    
    var tempo = await db.rawQuery('''
      SELECT SUM(m.duracao) as total 
      FROM musicas m JOIN logs_reproducao l ON m.id = l.musica_id 
      WHERE l.timestamp LIKE ?
    ''', [anoFiltro]);
    
    return {
      'musicas': musicasTop,
      'artistas': topArtistasPrincipais.take(5).toList(), 
      'ritmos': ritmos,
      'topAlbums': topAlbums,
      'minutos': ((tempo.first['total'] as int? ?? 0) / 1000 / 60).floor(),
    };
  }
}