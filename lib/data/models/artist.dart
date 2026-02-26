class Artista {
  final String nome;
  final String? bio;
  final String? fotoPath;
  final String? fotoUrl;

  Artista({
    required this.nome,
    this.bio,
    this.fotoPath,
    this.fotoUrl,
  });

  factory Artista.fromMap(Map<String, dynamic> map) {
    return Artista(
      nome: map['nome'],
      bio: map['bio'],
      fotoPath: map['foto_path'],
      fotoUrl: map['foto_url'],
    );
  }
}