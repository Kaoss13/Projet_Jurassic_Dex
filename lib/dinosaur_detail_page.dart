
import 'package:flutter/material.dart';
import 'dinosaur.dart';

bool isNetworkPath(String? p) {
  if (p == null) return false;
  final trimmed = p.trim();
  final uri = Uri.tryParse(trimmed);
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
}

class DinosaurDetailPage extends StatefulWidget {
  final Dinosaur dino;
  const DinosaurDetailPage({super.key, required this.dino});

  @override
  State<DinosaurDetailPage> createState() => _DinosaurDetailPageState();
}

class _DinosaurDetailPageState extends State<DinosaurDetailPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  Dinosaur get dino => widget.dino;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.8, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
    ));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final path = dino.imagePath.trim();
    final network = isNetworkPath(path);

    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: Text(dino.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green.shade900,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Image avec Hero animation
            Hero(
              tag: 'dino_${dino.id}',
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Colors.green.shade500, Colors.green.shade600]),
                  ),
                  child: network
                      ? Image.network(path, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 48))
                      : Image.asset(path.isEmpty ? 'assets/images/LogoJurassicDex.png' : path,
                      fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 48)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Contenu animé (fade + slide)
            FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (dino.era.isNotEmpty)
                        Text(dino.era, style: text.titleMedium?.copyWith(color: Colors.red.shade700, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      _StatRow(dino: dino),
                      const SizedBox(height: 16),
                      Text(dino.description.isEmpty ? 'Pas de description disponible.' : dino.description,
                          style: text.bodyLarge?.copyWith(fontSize: 16)),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final Dinosaur dino;
  const _StatRow({required this.dino});
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _StatTile(icon: Icons.height, label: 'Taille', value: '${dino.heightMeters.toStringAsFixed(1)} m'),
        _StatTile(icon: Icons.straighten, label: 'Longueur', value: '${dino.lengthMeters.toStringAsFixed(1)} m'),
        _StatTile(icon: Icons.scale, label: 'Poids', value: '${dino.weight.toStringAsFixed(1)} kg'),
        _StatTile(icon: Icons.restaurant, label: 'Régime', value: dietLabel(dino.diet)),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _StatTile({required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.green.shade800),
          const SizedBox(width: 8),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(value),
            ]),
          ),
        ],
      ),
    );
  }
}
