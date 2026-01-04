
// lib/services/dino_api.dart
import 'dart:io';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart'; // MediaType

import '../dinosaur.dart'; // <-- chemin corrigé (le service est dans lib/services)

class DinoApi {
  /// Base URL (peut être passé via --dart-define=API_BASE_URL=...)
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3010',
  );

  /// Base pour les images statiques servies par Express
  static String get imagesBase => '$baseUrl/images/';

  static final http.Client _client = http.Client();

  // ---------------------------------------------------------------------------
  // LIST
  // ---------------------------------------------------------------------------
  static Future<List<Dinosaur>> fetchDinosaurs() async {
    final uri = Uri.parse('$baseUrl/dinosaurs');
    final res = await _client.get(uri).timeout(const Duration(seconds: 15));

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as List<dynamic>;

      // L’API peut renvoyer ImageUrl (filename) OU ImagePublicUrl (/images/xxx).
      // On supporte les deux, en préférant ImagePublicUrl si présent.
      return data.map((e) {
        final m = e as Map<String, dynamic>;
        final ipu = (m['ImagePublicUrl'] ?? '').toString();
        if (ipu.isNotEmpty) {
          // Si relatif (/images/...), on le rend absolu
          final full = ipu.startsWith('http') ? ipu : '$baseUrl$ipu';
          m['ImageUrl'] = full; // on pose l’URL complète pour fromJson
          return Dinosaur.fromJson(m, baseImageUrl: '');
        } else {
          // Sinon, on compose depuis le filename
          return Dinosaur.fromJson(m, baseImageUrl: imagesBase);
        }
      }).toList();
    }

    throw Exception('API error ${res.statusCode}: ${res.body}');
  }

  // ---------------------------------------------------------------------------
  // CREATE (POST /dinosaurs) - multipart, image optionnelle
  // ---------------------------------------------------------------------------
  static Future<bool> createDinosaur({
    required String name,
    required double height,
    required double weight,
    required double length,
    required String era,
    required String food,
    String? description,
    String? imageFilePath, // chemin du JPEG compressé (nullable)
  }) async {
    final uri = Uri.parse('$baseUrl/dinosaurs');
    final request = http.MultipartRequest('POST', uri)
      ..fields['Name'] = name
      ..fields['Height'] = height.toString()
      ..fields['Weight'] = weight.toString()
      ..fields['Length'] = length.toString()
      ..fields['Era'] = era
      ..fields['Food'] = food
      ..fields['ImageUrl'] = '' // placeholder si pas d’image (côté serveur: req.file)
      ..fields['Description'] = description ?? '';

    if (imageFilePath != null && imageFilePath.trim().isNotEmpty) {
      final bytes = await File(imageFilePath).readAsBytes();
      final file = http.MultipartFile.fromBytes(
        'image', // champ attendu par multer.single('image')
        bytes,
        filename: 'upload_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: MediaType('image', 'jpeg'), // force JPEG
      );
      request.files.add(file);
    }

    final res = await http.Response.fromStream(await request.send());
    if (res.statusCode == 201) return true;

    throw Exception('Create failed ${res.statusCode}: ${res.body}');
  }

  // ---------------------------------------------------------------------------
  // DELETE (DELETE /dinosaurs/:id)
  // ---------------------------------------------------------------------------
  static Future<void> deleteDinosaur(int id) async {
    final uri = Uri.parse('$baseUrl/dinosaurs/$id');
    final res = await _client.delete(uri);
    if (res.statusCode != 204) {
      throw Exception('Delete failed ${res.statusCode}: ${res.body}');
    }
  }

  // ---------------------------------------------------------------------------
  // UPDATE (PUT /dinosaurs/:id) - multipart, image optionnelle
  // ---------------------------------------------------------------------------
  static Future<bool> updateDinosaur({
    required int id,
    required String name,
    required double height,
    required double weight,
    required double length,
    required String era,
    required String food,
    String? description,
    String? imageFilePath,      // si null, on conserve l’image actuelle via ImageUrl
    String? currentImageFileName, // filename actuel (extrait de l’URL)
  }) async {
    final uri = Uri.parse('$baseUrl/dinosaurs/$id');
    final request = http.MultipartRequest('PUT', uri)
      ..fields['Name'] = name
      ..fields['Height'] = height.toString()
      ..fields['Weight'] = weight.toString()
      ..fields['Length'] = length.toString()
      ..fields['Era'] = era
      ..fields['Food'] = food
      ..fields['ImageUrl'] = currentImageFileName ?? '' // côté serveur, utilisé si pas de nouveau fichier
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

    throw Exception('Update failed ${res.statusCode}: ${res.body}');
  }
}
