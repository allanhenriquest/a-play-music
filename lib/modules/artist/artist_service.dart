// import 'dart:convert';
// // Para logs coloridos no console
// import 'package:flutter/foundation.dart'; 
// import 'package:http/http.dart' as http;

// class ArtistService {
//   static const String _apiKey = "22f23ea4435ca2bb529a4fc7f5e8bf94"; 
//   static const String _baseUrl = "https://ws.audioscrobbler.com/2.0/";

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ArtistService {
  /// Busca exclusivamente o URL da foto real no Deezer (Alta Qualidade)
  static Future<String?> buscarFotoInternet(String nome) async {
    try {
      final url = Uri.parse("https://api.deezer.com/search/artist?q=${Uri.encodeComponent(nome)}");
      final response = await http.get(url).timeout(const Duration(seconds: 5));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['data'] != null && (data['data'] as List).isNotEmpty) {
          // Retorna a imagem grande ('picture_big') do primeiro resultado
          return data['data'][0]['picture_big'].toString();
        }
      }
    } catch (e) {
      debugPrint("Erro ao buscar foto Deezer para $nome: $e");
    }
    return null;
  }
}