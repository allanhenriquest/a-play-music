class Musica {
  final int? id;
  final int mediaId;     // ID real vindo do MediaStore
  final String path;
  final String titulo;
  final String artista;
  final String album;
  final int duracao;
  final int track;
  final int ano;         
  final int? dominantColor; // NOVO: Cor predominante para o player dinâmico
  bool isFavorito;       

  Musica({
    this.id,
    required this.mediaId,
    required this.path,
    required this.titulo,
    required this.artista,
    required this.album,
    required this.duracao,
    required this.track,
    this.ano = 0,        
    this.dominantColor, // NOVO
    this.isFavorito = false,
  });

  factory Musica.fromMap(Map<String, dynamic> map) {
    // Lógica de limpeza do track v10 preservada
    int rawTrack = map['track'] ?? 0;
    int cleanTrack = rawTrack > 0 
        ? (rawTrack > 1000 ? rawTrack % 1000 : rawTrack) 
        : 0;

    return Musica(
      id: map['id'],
      mediaId: map['media_id'],
      path: map['path'],
      titulo: map['titulo'] ?? "Desconhecido",
      artista: map['artista'] ?? "Artista Desconhecido",
      album: map['album'] ?? "Álbum Desconhecido",
      duracao: map['duracao'] ?? 0,
      track: cleanTrack,
      ano: map['ano'] ?? 0,
      dominantColor: map['dominant_color'], // NOVO: Mapeamento da cor do banco
      isFavorito: map['is_favorito'] == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'media_id': mediaId,
      'path': path,
      'titulo': titulo,
      'artista': artista,
      'album': album,
      'duracao': duracao,
      'track': track,
      'ano': ano,
      'dominant_color': dominantColor, // NOVO: Persistência da cor
      'is_favorito': isFavorito ? 1 : 0,
    };
  }

  String get duracaoFormatada {
    final minutos = (duracao / 1000 / 60).floor();
    final segundos = ((duracao / 1000) % 60).floor();
    return '${minutos.toString().padLeft(2, '0')}:${segundos.toString().padLeft(2, '0')}';
  }
}