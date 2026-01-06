// Service API pour communiquer avec le backend Express

import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'dinosaur.dart';

class DinoApi {
  // URL du serveur backend
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3010',
  );

  static String get imagesBase => '$baseUrl/images/';
  static final http.Client _client = http.Client();

  // Récupère tous les dinosaures
  static Future<List<Dinosaur>> fetchDinosaurs() async {
    final uri = Uri.parse('$baseUrl/dinosaurs');
    final res = await _client.get(uri).timeout(const Duration(seconds: 15));

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as List<dynamic>;

      return data.map((e) {
        final m = e as Map<String, dynamic>;
        
        // L'API renvoie soit ImagePublicUrl soit ImageUrl
        final ipu = (m['ImagePublicUrl'] ?? '').toString();
        if (ipu.isNotEmpty) {
          final full = ipu.startsWith('http') ? ipu : '$baseUrl$ipu';
          m['ImageUrl'] = full;
          return Dinosaur.fromJson(m, baseImageUrl: '');
        } else {
          return Dinosaur.fromJson(m, baseImageUrl: imagesBase);
        }
      }).toList();
    }

    throw Exception('Erreur API ${res.statusCode}: ${res.body}');
  }

  // Crée un nouveau dinosaure (avec image optionnelle)
  static Future<bool> createDinosaur({
    required String name,
    required double height,
    required double weight,
    required double length,
    required String era,
    required String food,
    String? description,
    String? imageFilePath,
  }) async {
    final uri = Uri.parse('$baseUrl/dinosaurs');
    
    // MultipartRequest pour pouvoir envoyer un fichier image
    final request = http.MultipartRequest('POST', uri)
      ..fields['Name'] = name
      ..fields['Height'] = height.toString()
      ..fields['Weight'] = weight.toString()
      ..fields['Length'] = length.toString()
      ..fields['Era'] = era
      ..fields['Food'] = food
      ..fields['ImageUrl'] = ''
      ..fields['Description'] = description ?? '';

    // Ajout de l'image si fournie
    if (imageFilePath != null && imageFilePath.trim().isNotEmpty) {
      final bytes = await File(imageFilePath).readAsBytes();
      final file = http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: 'upload_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: MediaType('image', 'jpeg'),
      );
      request.files.add(file);
    }

    final res = await http.Response.fromStream(await request.send());
    
    if (res.statusCode == 201) return true;
    throw Exception('Création échouée ${res.statusCode}: ${res.body}');
  }

  // Supprime un dinosaure
  static Future<void> deleteDinosaur(int id) async {
    final uri = Uri.parse('$baseUrl/dinosaurs/$id');
    final res = await _client.delete(uri);
    
    if (res.statusCode != 204) {
      throw Exception('Suppression échouée ${res.statusCode}: ${res.body}');
    }
  }

  // Met à jour un dinosaure existant
  static Future<bool> updateDinosaur({
    required int id,
    required String name,
    required double height,
    required double weight,
    required double length,
    required String era,
    required String food,
    String? description,
    String? imageFilePath,
    String? currentImageFileName,
  }) async {
    final uri = Uri.parse('$baseUrl/dinosaurs/$id');
    
    final request = http.MultipartRequest('PUT', uri)
      ..fields['Name'] = name
      ..fields['Height'] = height.toString()
      ..fields['Weight'] = weight.toString()
      ..fields['Length'] = length.toString()
      ..fields['Era'] = era
      ..fields['Food'] = food
      ..fields['ImageUrl'] = currentImageFileName ?? ''
      ..fields['Description'] = description ?? '';

    if (imageFilePath != null && imageFilePath.trim().isNotEmpty) {
      final bytes = await File(imageFilePath).readAsBytes();
      final file = http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: 'upload_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: MediaType('image', 'jpeg'),
      );
      request.files.add(file);
    }

    final res = await http.Response.fromStream(await request.send());
    
    if (res.statusCode == 200) return true;
    throw Exception('Mise à jour échouée ${res.statusCode}: ${res.body}');
  }
}
