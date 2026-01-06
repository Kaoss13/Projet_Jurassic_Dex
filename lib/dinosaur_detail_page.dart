// Page de détails d'un dinosaure
// Affiche stats avec barres animées, description et infos

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dinosaur.dart';

bool isNetworkPath(String? p) {
  if (p == null) return false;
  final uri = Uri.tryParse(p.trim());
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
}

class DinosaurDetailPage extends StatefulWidget {
  final Dinosaur dino;
  const DinosaurDetailPage({super.key, required this.dino});

  @override
  State<DinosaurDetailPage> createState() => _DinosaurDetailPageState();
}

class _DinosaurDetailPageState extends State<DinosaurDetailPage> with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _statsController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  Dinosaur get dino => widget.dino;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 600), vsync: this);
    _statsController = AnimationController(duration: const Duration(milliseconds: 1200), vsync: this);
    
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.8, curve: Curves.easeOut));
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.2, 1.0, curve: Curves.easeOut)),
    );
    
    _controller.forward();
    Future.delayed(const Duration(milliseconds: 400), () => _statsController.forward());
  }

  @override
  void dispose() {
    _controller.dispose();
    _statsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final path = dino.imagePath.trim();
    final network = isNetworkPath(path);
    final dexNumber = '#${(dino.id ?? 0).toString().padLeft(3, '0')}';

    return Scaffold(
      backgroundColor: dietColor(dino.diet).withOpacity(0.1),
      body: CustomScrollView(
        slivers: [
          // AppBar avec image
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: dietColor(dino.diet),
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
                child: const Icon(Icons.arrow_back, color: Colors.white),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [dietColor(dino.diet), dietColor(dino.diet).withOpacity(0.7)],
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Positioned(right: -50, top: -50, child: Opacity(opacity: 0.1, child: Text('🦕', style: TextStyle(fontSize: 200)))),
                  // Hero pour l'animation de transition
                  Center(
                    child: Hero(
                      tag: 'dino_${dino.id}',
                      child: Container(
                        width: 200, height: 200,
                        margin: const EdgeInsets.only(top: 40),
                        child: network
                          ? Image.network(path, fit: BoxFit.contain, errorBuilder: (_, __, ___) => _buildPlaceholder())
                          : Image.asset(path.isEmpty ? 'assets/images/LogoJurassicDex.png' : path, fit: BoxFit.contain, errorBuilder: (_, __, ___) => _buildPlaceholder()),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 100, right: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20)),
                      child: Text(dexNumber, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Contenu
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5))],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 24),
                        _buildStatsSection(),
                        const SizedBox(height: 24),
                        _buildDescriptionSection(),
                        const SizedBox(height: 24),
                        _buildInfoCards(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() => Container(
    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
    child: const Center(child: Text('🦕', style: TextStyle(fontSize: 80))),
  );

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(dino.name, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: -0.5))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: dietColor(dino.diet), borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(dietIcon(dino.diet), color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                  Text(dietLabel(dino.diet), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
        if (dino.era.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            Icon(Icons.history, size: 18, color: eraColor(dino.era)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: eraColor(dino.era).withOpacity(0.2), borderRadius: BorderRadius.circular(12), border: Border.all(color: eraColor(dino.era))),
              child: Text(dino.era, style: TextStyle(color: eraColor(dino.era), fontWeight: FontWeight.bold)),
            ),
          ]),
        ],
      ],
    );
  }

  Widget _buildStatsSection() {
    // Valeurs max pour normaliser les barres
    const maxHeight = 20.0;
    const maxLength = 40.0;
    const maxWeight = 80000.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Statistiques', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _AnimatedStatBar(controller: _statsController, label: 'Taille', value: dino.heightMeters, maxValue: maxHeight, unit: 'm', icon: Icons.height, color: Colors.blue, delay: 0.0),
        const SizedBox(height: 12),
        _AnimatedStatBar(controller: _statsController, label: 'Longueur', value: dino.lengthMeters, maxValue: maxLength, unit: 'm', icon: Icons.straighten, color: Colors.green, delay: 0.15),
        const SizedBox(height: 12),
        _AnimatedStatBar(controller: _statsController, label: 'Poids', value: dino.weight, maxValue: maxWeight, unit: 'kg', icon: Icons.scale, color: Colors.orange, delay: 0.3),
      ],
    );
  }

  Widget _buildDescriptionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('A propos', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16)),
          child: Text(
            dino.description.isEmpty ? '🔍 Aucune information disponible pour ce specimen.' : dino.description,
            style: TextStyle(fontSize: 16, height: 1.5, color: Colors.grey.shade800),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCards() {
    return Row(
      children: [
        Expanded(child: _InfoCard(icon: Icons.restaurant, title: 'Regime', value: dietLabel(dino.diet), emoji: dietEmoji(dino.diet), color: dietColor(dino.diet))),
        const SizedBox(width: 12),
        Expanded(child: _InfoCard(icon: Icons.calendar_today, title: 'Periode', value: dino.era.isEmpty ? 'Inconnue' : dino.era, emoji: '🌍', color: eraColor(dino.era))),
      ],
    );
  }
}

// Barre de stat animée style Pokedex
class _AnimatedStatBar extends StatelessWidget {
  final AnimationController controller;
  final String label;
  final double value;
  final double maxValue;
  final String unit;
  final IconData icon;
  final Color color;
  final double delay;

  const _AnimatedStatBar({
    required this.controller, required this.label, required this.value,
    required this.maxValue, required this.unit, required this.icon,
    required this.color, required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (value / maxValue).clamp(0.0, 1.0);
    
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final progress = Curves.easeOut.transform(((controller.value - delay) / (1 - delay)).clamp(0.0, 1.0));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
              const Spacer(),
              Text('${(value * progress).toStringAsFixed(1)} $unit', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            ]),
            const SizedBox(height: 6),
            Container(
              height: 12,
              decoration: BoxDecoration(color: color.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: percentage * progress,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [color.withOpacity(0.7), color]),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 4)],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// Carte d'info (régime, période)
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String emoji;
  final Color color;

  const _InfoCard({required this.icon, required this.title, required this.value, required this.emoji, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.3))),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
