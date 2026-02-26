class Playlist {
  final int? id;
  final String nome;
  final String? capaPath; // Caminho da imagem no armazenamento do celular
  final int totalMusicas; // Utilizado para exibir a contagem na interface

  Playlist({
    this.id,
    required this.nome,
    this.capaPath,
    this.totalMusicas = 0,
  });

  /// Constrói um objeto Playlist a partir de um Map vindo do banco de dados SQFlite
  factory Playlist.fromMap(Map<String, dynamic> map) {
    return Playlist(
      id: map['id'],
      nome: map['nome'] ?? 'Playlist Sem Nome',
      capaPath: map['capa_path'],
      // O totalFaixas pode vir de um JOIN com a tabela playlist_musicas futuramente
      totalMusicas: map['total_faixas'] ?? 0, 
    );
  }

  /// Converte o objeto Playlist em um Map para ser salvo no banco de dados
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'capa_path': capaPath,
    };
  }
}