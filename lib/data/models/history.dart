class Historico {
  final int? id;
  final int musicaId; // ID da música tocada, conectando com a tabela musicas
  final DateTime timestamp; // O momento exato em que foi tocada

  Historico({
    this.id,
    required this.musicaId,
    required this.timestamp,
  });

  /// Constrói um objeto Historico a partir de um Map vindo do banco de dados (SQFlite)
  factory Historico.fromMap(Map<String, dynamic> map) {
    return Historico(
      id: map['id'],
      musicaId: map['musica_id'],
      // Converte a string ISO 8601 salva no banco de volta para um objeto DateTime do Dart
      timestamp: DateTime.parse(map['timestamp']),
    );
  }

  /// Converte o objeto Historico em um Map para ser salvo no banco de dados
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'musica_id': musicaId,
      // Salva a data e hora no formato padrão do SQFlite (ISO 8601)
      'timestamp': timestamp.toIso8601String(),
    };
  }
}