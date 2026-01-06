// Page principale - liste des dinosaures avec recherche et filtres

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'EditDinosaurPage.dart';
import 'dinosaur.dart';
import 'dinosaur_detail_page.dart';
import 'DinoApi.dart';
import 'AddDinosaurPage.dart';

bool isNetworkPath(String? p) {
  if (p == null) return false;
  final uri = Uri.tryParse(p.trim());
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late Future<List<Dinosaur>> _future;
  List<Dinosaur> _allDinos = [];
  List<Dinosaur> _filteredDinos = [];
  
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  DietType? _selectedDiet;
  bool _showFilters = false;
  bool _showOnlyFavorites = false;
  
  Set<int> _favorites = {};
  static const String _favoritesKey = 'jurassicdex_favorites';

  late AnimationController _filterAnimController;
  late Animation<double> _filterAnimation;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _future = _loadDinos();
    
    _filterAnimController = AnimationController(duration: const Duration(milliseconds: 300), vsync: this);
    _filterAnimation = CurvedAnimation(parent: _filterAnimController, curve: Curves.easeInOut);
    _searchController.addListener(_onSearchChanged);
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final favList = prefs.getStringList(_favoritesKey) ?? [];
    setState(() {
      _favorites = favList.map((e) => int.tryParse(e)).whereType<int>().toSet();
    });
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, _favorites.map((e) => e.toString()).toList());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _filterAnimController.dispose();
    super.dispose();
  }

  Future<List<Dinosaur>> _loadDinos() async {
    final dinos = await DinoApi.fetchDinosaurs();
    setState(() {
      _allDinos = dinos;
      _applyFilters();
    });
    return dinos;
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.toLowerCase();
      _applyFilters();
    });
  }

  void _applyFilters() {
    _filteredDinos = _allDinos.where((dino) {
      if (_showOnlyFavorites && !_favorites.contains(dino.id)) return false;
      if (_searchQuery.isNotEmpty) {
        final matchesName = dino.name.toLowerCase().contains(_searchQuery);
        final matchesEra = dino.era.toLowerCase().contains(_searchQuery);
        if (!matchesName && !matchesEra) return false;
      }
      if (_selectedDiet != null && dino.diet != _selectedDiet) return false;
      return true;
    }).toList();
  }

  void _toggleFilters() {
    setState(() {
      _showFilters = !_showFilters;
      _showFilters ? _filterAnimController.forward() : _filterAnimController.reverse();
    });
  }

  void _toggleFavorite(int? id) {
    if (id == null) return;
    HapticFeedback.lightImpact();
    setState(() {
      _favorites.contains(id) ? _favorites.remove(id) : _favorites.add(id);
    });
    _saveFavorites();
  }

  Future<void> _refresh() async {
    final dinos = await DinoApi.fetchDinosaurs();
    setState(() {
      _allDinos = dinos;
      _applyFilters();
      _future = Future.value(dinos);
    });
  }

  Future<void> _onAddPressed() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddDinosaurPage()),
    );
    if (created == true) {
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [Icon(Icons.check_circle, color: Colors.white), SizedBox(width: 12), Text('Dinosaure ajoute au Dex !')]),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchBar(),
            SizeTransition(sizeFactor: _filterAnimation, child: _buildFilterSection()),
            _buildStatsBar(),
            Expanded(child: _buildDinoList()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onAddPressed,
        backgroundColor: Colors.green.shade700,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nouveau', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.green.shade800, Colors.green.shade600], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
        boxShadow: [BoxShadow(color: Colors.green.shade900.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
            child: const Text('🦕', style: TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('JurassicDex', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.2)),
                Text('Encyclopedie des dinosaures', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8))),
              ],
            ),
          ),
          IconButton(
            onPressed: _toggleFilters,
            icon: AnimatedRotation(
              turns: _showFilters ? 0.5 : 0,
              duration: const Duration(milliseconds: 300),
              child: Icon(_showFilters ? Icons.filter_list_off : Icons.filter_list, color: Colors.white, size: 28),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Rechercher un dinosaure...',
          hintStyle: TextStyle(color: Colors.grey.shade500),
          prefixIcon: Icon(Icons.search, color: Colors.green.shade700),
          suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(icon: const Icon(Icons.clear), onPressed: () => _searchController.clear())
            : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.green.shade200, width: 2)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.green.shade600, width: 2)),
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Regime alimentaire', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildDietChip(null, 'Tous', Icons.select_all, Colors.grey),
                ...DietType.values.map((d) => _buildDietChip(d, dietLabel(d), dietIcon(d), dietColor(d))),
              ],
            ),
          ),
          if (_selectedDiet != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton.icon(
                onPressed: () => setState(() { _selectedDiet = null; _applyFilters(); }),
                icon: const Icon(Icons.clear_all, size: 18),
                label: const Text('Reinitialiser'),
                style: TextButton.styleFrom(foregroundColor: Colors.red.shade400),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDietChip(DietType? diet, String label, IconData icon, Color color) {
    final isSelected = _selectedDiet == diet;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Icon(icon, size: 16, color: isSelected ? Colors.white : color), const SizedBox(width: 4), Text(label)],
        ),
        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
        selectedColor: color,
        backgroundColor: Colors.white,
        checkmarkColor: Colors.white,
        onSelected: (_) {
          HapticFeedback.selectionClick();
          setState(() { _selectedDiet = diet; _applyFilters(); });
        },
      ),
    );
  }

  Widget _buildStatsBar() {
    final total = _allDinos.length;
    final showing = _filteredDinos.length;
    final favCount = _favorites.length;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(icon: Icons.catching_pokemon, label: 'Total', value: '$total', color: Colors.green),
          _StatItem(icon: Icons.visibility, label: 'Affiches', value: '$showing', color: Colors.blue),
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() { _showOnlyFavorites = !_showOnlyFavorites; _applyFilters(); });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _showOnlyFavorites ? Colors.red.shade50 : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: _showOnlyFavorites ? Border.all(color: Colors.red.shade300, width: 2) : null,
              ),
              child: _StatItem(icon: _showOnlyFavorites ? Icons.favorite : Icons.favorite_border, label: 'Favoris', value: '$favCount', color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDinoList() {
    return RefreshIndicator(
      onRefresh: _refresh,
      color: Colors.green.shade700,
      child: FutureBuilder<List<Dinosaur>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return _buildLoadingState();
          if (snapshot.hasError) return _buildErrorState(snapshot.error);
          if (_filteredDinos.isEmpty && _allDinos.isNotEmpty) return _buildEmptyFilterState();
          if (_filteredDinos.isEmpty) return _buildEmptyState();
          
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: _filteredDinos.length,
            itemBuilder: (context, index) {
              final dino = _filteredDinos[index];
              return Dismissible(
                key: Key('dino_${dino.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Colors.red.shade300, Colors.red.shade600]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [Icon(Icons.delete_forever, color: Colors.white, size: 32), SizedBox(height: 4), Text('Supprimer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))],
                  ),
                ),
                confirmDismiss: (direction) => _confirmDelete(dino),
                onDismissed: (direction) => _deleteDino(dino),
                child: _DinoCard(
                  dino: dino, index: index,
                  isFavorite: _favorites.contains(dino.id),
                  onFavoriteToggle: () => _toggleFavorite(dino.id),
                  onEdited: _refresh, onDeleted: _refresh,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: 5,
      itemBuilder: (context, index) => _buildSkeletonCard(),
    );
  }

  Widget _buildSkeletonCard() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        height: 140,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Widget _buildErrorState(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('😵', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            const Text('Oups ! Une meteorite a frappe le serveur...', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('$error', style: TextStyle(color: Colors.grey.shade600), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Reessayer'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700, foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🥚', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          const Text('Aucun dinosaure decouvert', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Ajoutez votre premier specimen !', style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _buildEmptyFilterState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🔍', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          const Text('Aucun resultat', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => setState(() { _selectedDiet = null; _searchController.clear(); _applyFilters(); }),
            icon: const Icon(Icons.clear_all),
            label: const Text('Reinitialiser les filtres'),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(Dinosaur dino) async {
    if (dino.id == null) return false;
    HapticFeedback.mediumImpact();
    return await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [Text('🦴 ', style: TextStyle(fontSize: 24)), Expanded(child: Text('Extinction confirmee ?'))]),
        content: Text('Voulez-vous vraiment supprimer "${dino.name}" du Dex ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;
  }

  Future<void> _deleteDino(Dinosaur dino) async {
    try {
      await DinoApi.deleteDinosaur(dino.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [const Icon(Icons.delete, color: Colors.white), const SizedBox(width: 12), Text('${dino.name} a disparu...')]),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        _refresh();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
        _refresh();
      }
    }
  }
}

// Widget pour afficher une stat
class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatItem({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16)),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ],
    );
  }
}

// Carte d'un dinosaure dans la liste
class _DinoCard extends StatefulWidget {
  final Dinosaur dino;
  final int index;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;
  final VoidCallback? onEdited;
  final VoidCallback? onDeleted;

  const _DinoCard({required this.dino, required this.index, required this.isFavorite, required this.onFavoriteToggle, this.onEdited, this.onDeleted});

  @override
  State<_DinoCard> createState() => _DinoCardState();
}

class _DinoCardState extends State<_DinoCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  Dinosaur get dino => widget.dino;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 150), vsync: this);
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails d) { _controller.forward(); setState(() => _isPressed = true); }
  void _onTapUp(TapUpDetails d) { _controller.reverse(); setState(() => _isPressed = false); }
  void _onTapCancel() { _controller.reverse(); setState(() => _isPressed = false); }

  void _navigateToDetail() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => DinosaurDetailPage(dino: dino),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  void _showQuickActions() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Row(
              children: [
                _buildDinoImage(size: 60),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('#${(dino.id ?? 0).toString().padLeft(3, '0')}', style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
                      Text(dino.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      _buildDietBadge(),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _QuickAction(icon: Icons.visibility, color: Colors.blue, title: 'Voir les details', onTap: () { Navigator.pop(ctx); _navigateToDetail(); }),
            _QuickAction(
              icon: widget.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: Colors.red,
              title: widget.isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
              onTap: () { Navigator.pop(ctx); widget.onFavoriteToggle(); },
            ),
            _QuickAction(
              icon: Icons.edit, color: Colors.orange, title: 'Modifier',
              onTap: () async {
                Navigator.pop(ctx);
                final updated = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => EditDinosaurPage(dino: dino)));
                if (updated == true) widget.onEdited?.call();
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildDinoImage({double size = 80}) {
    final path = dino.imagePath.trim();
    final isNet = isNetworkPath(path);
    return Hero(
      tag: 'dino_${dino.id}',
      child: Container(
        width: size, height: size,
        decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.green.shade200, width: 2)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: isNet
            ? Image.network(path, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _buildPlaceholder())
            : Image.asset(path.isEmpty ? 'assets/images/LogoJurassicDex.png' : path, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _buildPlaceholder()),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() => Container(color: Colors.green.shade100, child: const Center(child: Text('🦕', style: TextStyle(fontSize: 32))));

  Widget _buildDietBadge() {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: dietColor(dino.diet).withOpacity(0.2), borderRadius: BorderRadius.circular(8), border: Border.all(color: dietColor(dino.diet), width: 1)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(dietEmoji(dino.diet), style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(dietLabel(dino.diet), style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: dietColor(dino.diet))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dexNumber = '#${(dino.id ?? widget.index + 1).toString().padLeft(3, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        onTap: _navigateToDetail,
        onLongPress: _showQuickActions,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.green.shade400, Colors.green.shade600], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.green.shade300.withOpacity(_isPressed ? 0.3 : 0.5), blurRadius: _isPressed ? 4 : 8, offset: Offset(0, _isPressed ? 2 : 4))],
            ),
            child: Stack(
              children: [
                Positioned(right: -20, bottom: -20, child: Opacity(opacity: 0.1, child: Text('🦖', style: TextStyle(fontSize: 100)))),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      _buildDinoImage(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(dexNumber, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white.withOpacity(0.7))),
                            Text(dino.name.isEmpty ? 'Inconnu' : dino.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            if (dino.era.isNotEmpty)
                              Row(children: [
                                Icon(Icons.history, size: 14, color: Colors.yellow.shade200),
                                const SizedBox(width: 4),
                                Flexible(child: Text(dino.era, style: TextStyle(fontSize: 12, color: Colors.yellow.shade200), maxLines: 1, overflow: TextOverflow.ellipsis)),
                              ]),
                            const SizedBox(height: 6),
                            Row(children: [
                              _MiniStat(icon: Icons.height, value: '${dino.heightMeters.toStringAsFixed(1)}m'),
                              const SizedBox(width: 8),
                              _MiniStat(icon: Icons.straighten, value: '${dino.lengthMeters.toStringAsFixed(1)}m'),
                              const SizedBox(width: 8),
                              _MiniStat(icon: Icons.scale, value: '${dino.weight.toStringAsFixed(0)}kg'),
                            ]),
                          ],
                        ),
                      ),
                      Column(children: [
                        GestureDetector(
                          onTap: () async {
                            final updated = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => EditDinosaurPage(dino: dino)));
                            if (updated == true) widget.onEdited?.call();
                          },
                          child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.blue.shade400, shape: BoxShape.circle), child: const Icon(Icons.edit, color: Colors.white, size: 18)),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: widget.onFavoriteToggle,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: widget.isFavorite ? Colors.red.shade400 : Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                            child: Icon(widget.isFavorite ? Icons.favorite : Icons.favorite_border, color: Colors.white, size: 18),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: dietColor(dino.diet), shape: BoxShape.circle), child: Icon(dietIcon(dino.diet), color: Colors.white, size: 14)),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  const _MiniStat({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 12, color: Colors.white70), const SizedBox(width: 2), Text(value, style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold))],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.color, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
      onTap: onTap,
    );
  }
}
