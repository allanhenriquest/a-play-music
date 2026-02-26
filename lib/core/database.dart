import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseProvider {
  // Singleton
  static final DatabaseProvider instance = DatabaseProvider._init();
  static Database? _database;

  DatabaseProvider._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('aplay_final_v6.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 13, // ATUALIZADO: Versão 13 para suporte a cores dinâmicas
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
      // PRAGMA foreign_keys = ON garante que eliminar uma playlist também elimina as relações
      onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 7) {
      await db.execute('ALTER TABLE musicas ADD COLUMN track INTEGER DEFAULT 0');
    }
    if (oldVersion < 8) {
      await db.execute('ALTER TABLE musicas ADD COLUMN media_id INTEGER');
    }
    if (oldVersion < 10) {
      await db.execute('ALTER TABLE musicas ADD COLUMN ano INTEGER DEFAULT 0');
    }
    if (oldVersion < 11) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS playlist_musicas (
          playlist_id INTEGER,
          musica_id INTEGER,
          ordem INTEGER,
          PRIMARY KEY (playlist_id, musica_id),
          FOREIGN KEY (playlist_id) REFERENCES playlists (id) ON DELETE CASCADE,
          FOREIGN KEY (musica_id) REFERENCES musicas (id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 12) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS artistas (
          nome TEXT PRIMARY KEY,
          bio TEXT,
          foto_path TEXT,
          foto_url TEXT,
          ultima_atualizacao TEXT
        )
      ''');
    }
    // NOVO: Migração para a versão 13 (Suporte a Cores Predominantes)
    if (oldVersion < 13) {
      await db.execute('ALTER TABLE musicas ADD COLUMN dominant_color INTEGER');
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE musicas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        media_id INTEGER,
        path TEXT UNIQUE, 
        titulo TEXT,
        artista TEXT,
        album TEXT,
        genero TEXT, 
        duracao INTEGER,
        track INTEGER DEFAULT 0,
        ano INTEGER DEFAULT 0,
        is_favorito INTEGER DEFAULT 0,
        dominant_color INTEGER -- ADICIONADO PARA VERSÃO 13
      )
    ''');

    await db.execute('''
      CREATE TABLE logs_reproducao (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        musica_id INTEGER,
        timestamp TEXT, 
        FOREIGN KEY (musica_id) REFERENCES musicas (id) ON DELETE CASCADE
      )
    ''');
    
    await db.execute('''
      CREATE TABLE playlists (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        capa_path TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE playlist_musicas (
        playlist_id INTEGER,
        musica_id INTEGER,
        ordem INTEGER,
        PRIMARY KEY (playlist_id, musica_id),
        FOREIGN KEY (playlist_id) REFERENCES playlists (id) ON DELETE CASCADE,
        FOREIGN KEY (musica_id) REFERENCES musicas (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE artistas (
        nome TEXT PRIMARY KEY,
        bio TEXT,
        foto_path TEXT,
        foto_url TEXT,
        ultima_atualizacao TEXT
      )
    ''');
  }
}