
import 'package:flutter/material.dart';

enum DietType { carnivore, herbivore, omnivore, insectivore, piscivore }

String dietLabel(DietType d) {
  switch (d) {
    case DietType.carnivore: return 'Carnivore';
    case DietType.herbivore: return 'Herbivore';
    case DietType.omnivore: return 'Omnivore';
    case DietType.insectivore: return 'Insectivore';
    case DietType.piscivore: return 'Piscivore';
  }
}

/// Retourne l'emoji correspondant au régime
String dietEmoji(DietType d) {
  switch (d) {
    case DietType.carnivore: return '🥩';
    case DietType.herbivore: return '🌿';
    case DietType.omnivore: return '🍽️';
    case DietType.insectivore: return '🐛';
    case DietType.piscivore: return '🐟';
  }
}

/// Retourne la couleur associée au régime
Color dietColor(DietType d) {
  switch (d) {
    case DietType.carnivore: return Colors.red.shade400;
    case DietType.herbivore: return Colors.green.shade400;
    case DietType.omnivore: return Colors.orange.shade400;
    case DietType.insectivore: return Colors.brown.shade400;
    case DietType.piscivore: return Colors.blue.shade400;
  }
}

/// Retourne l'icône associée au régime
IconData dietIcon(DietType d) {
  switch (d) {
    case DietType.carnivore: return Icons.restaurant;
    case DietType.herbivore: return Icons.eco;
    case DietType.omnivore: return Icons.dining;
    case DietType.insectivore: return Icons.bug_report;
    case DietType.piscivore: return Icons.water;
  }
}

/// Liste des ères géologiques connues
const List<String> knownEras = [
  'Trias',
  'Jurassique',
  'Crétacé',
  'Triassic',
  'Jurassic', 
  'Cretaceous',
];

/// Retourne la couleur associée à l'ère
Color eraColor(String era) {
  final e = era.toLowerCase();
  if (e.contains('trias')) return Colors.purple.shade300;
  if (e.contains('juras')) return Colors.teal.shade400;
  if (e.contains('cret') || e.contains('créta')) return Colors.amber.shade600;
  return Colors.grey.shade400;
}

/// Retourne l'icône associée à l'ère
IconData eraIcon(String era) {
  final e = era.toLowerCase();
  if (e.contains('trias')) return Icons.looks_one;
  if (e.contains('juras')) return Icons.looks_two;
  if (e.contains('cret') || e.contains('créta')) return Icons.looks_3;
  return Icons.history;
}

DietType dietFromString(String? s) {
  final v = (s ?? '').toLowerCase().trim();
  switch (v) {
    case 'meat':
    case 'carnivore':
      return DietType.carnivore;
    case 'herb':
    case 'herbivore':
    case 'plants':
      return DietType.herbivore;
    case 'omnivore':
      return DietType.omnivore;
    case 'insectivore':
    case 'insects':
      return DietType.insectivore;
    case 'fish':
    case 'piscivore':
      return DietType.piscivore;
    default:
      return DietType.omnivore;
  }
}

class Dinosaur {
  final int? id;
  final String name;
  final String imagePath;         // peut être soit un asset, soit une URL complète
  final double heightMeters;
  final double lengthMeters;
  final String era;
  final String description;
  final DietType diet;
  final double weight;

  const Dinosaur({
    this.id,
    required this.name,
    required this.imagePath,
    required this.heightMeters,
    required this.lengthMeters,
    required this.description,
    required this.diet,
    required this.weight,
    this.era = '',
  });

  factory Dinosaur.fromJson(Map<String, dynamic> j, {String baseImageUrl = ''}) {
    double toDouble(dynamic x) {
      if (x == null) return 0.0;
      if (x is num) return x.toDouble();
      return double.tryParse(x.toString()) ?? 0.0;
    }

    final imageUrl = (j['ImageUrl'] ?? '').toString();
    final fullImagePath = imageUrl.startsWith('http')
        ? imageUrl
        : (baseImageUrl.isNotEmpty ? baseImageUrl + imageUrl : imageUrl);

    return Dinosaur(
      id: (j['Id'] is num) ? (j['Id'] as num).toInt() : int.tryParse('${j['Id'] ??''}'),
      name: (j['Name'] ?? '').toString(),
      imagePath: fullImagePath,
      heightMeters: toDouble(j['Height']),
      lengthMeters: toDouble(j['Length']),
      description: (j['Description'] ?? '').toString(),
      diet: dietFromString(j['Food']?.toString()),
      weight: toDouble(j['Weight']),
      era: (j['Era'] ?? '').toString(),
    );
  }
}
