
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'EditDinosaurPage.dart';
import 'dinosaur.dart';
import 'dinosaur_detail_page.dart';
import 'DinoApi.dart';
import 'AddDinosaurPage.dart';

bool isNetworkPath(String? p) {
  if (p == null) return false;
  final trimmed = p.trim();
  final uri = Uri.tryParse(trimmed);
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
  
  // Recherche et filtres
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  DietType? _selectedDiet;
  bool _showFilters = false;
  
  // Favoris
  final Set<int> _favorites = {};

  // Animation des filtres
  late AnimationController _filterAnimController;
  late Animation<double> _filterAnimation;

  @override
  void initState() {
    super.initState();
    _future = _loadDinos();
    _filterAnimController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _filterAnimation = CurvedAnimation(parent: _filterAnimController, curve: Curves.easeInOut);
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _filterAnimController.dispose();
    super.dispose();
  }

  Future<List<Dinosaur>> _loadDinos() async {
    final dinos = await DinoApi.fetchDinosaurs();
    _allDinos = dinos;
    _applyFilters();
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
      if (_showFilters) {
        _filterAnimController.forward();
      } else {
        _filterAnimController.reverse();
      }
    });
  }

  void _toggleFavorite(int? id) {
    if (id == null) return;
    HapticFeedback.lightImpact();
    setState(() {
      if (_favorites.contains(id)) {
        _favorites.remove(id);
      } else {
        _favorites.add(id);
      }
    });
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
            content: const Row(children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Text('Dinosaure ajouté au Dex !'),
            ]),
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
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: const Text(
          'JurassicDex',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 26),
        ),
        centerTitle: true,
        backgroundColor: Colors.green.shade900,
        elevation: 6,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 28, color: Colors.black), // Icône noire
            tooltip: 'Ajouter un dinosaure',
            onPressed: _onAddPressed,
          ),
        ],

      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Dinosaur>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return ListView(children: const [
                SizedBox(height: 300),
                Center(child: CircularProgressIndicator(color: Colors.green)),
              ]);
            }
            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Erreur: ${snapshot.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _refresh,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700),
                    child: const Text('Réessayer'),
                  ),
                ],
              );
            }
            final dinos = snapshot.data ?? const <Dinosaur>[];
            if (dinos.isEmpty) {
              return ListView(children: const [
                SizedBox(height: 100),
                Center(child: Text('Aucun dinosaure trouvé.', style: TextStyle(fontSize: 18))),
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: dinos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final dino = dinos[index];
                // Swipe-to-delete gesture
                return Dismissible(
                  key: Key('dino_${dino.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.delete, color: Colors.white, size: 32),
                  ),
                  confirmDismiss: (direction) async {
                    if (dino.id == null) return false;
                    return await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Supprimer le dinosaure'),
                        content: Text('Voulez-vous vraiment supprimer "${dino.name}" ?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            child: const Text('Supprimer'),
                          ),
                        ],
                      ),
                    ) ?? false;
                  },
                  onDismissed: (direction) async {
                    try {
                      await DinoApi.deleteDinosaur(dino.id!);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Dinosaure supprimé')),
                        );
                        _refresh();
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Erreur suppression: $e')),
                        );
                        _refresh(); // Refresh to restore the item
                      }
                    }
                  },
                  child: _DinoCard(dino: dino, onEdited: _refresh, onDeleted: _refresh),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _DinoCard extends StatefulWidget {
  final Dinosaur dino;
  final VoidCallback? onEdited;
  final VoidCallback? onDeleted;
  const _DinoCard({required this.dino, this.onEdited, this.onDeleted});

  @override
  State<_DinoCard> createState() => _DinoCardState();
}

class _DinoCardState extends State<_DinoCard> with SingleTickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  Dinosaur get dino => widget.dino;
  VoidCallback? get onEdited => widget.onEdited;
  VoidCallback? get onDeleted => widget.onDeleted;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _scaleController.forward();
    setState(() => _isPressed = true);
  }

  void _onTapUp(TapUpDetails details) {
    _scaleController.reverse();
    setState(() => _isPressed = false);
  }

  void _onTapCancel() {
    _scaleController.reverse();
    setState(() => _isPressed = false);
  }

  // Long press action - affiche un menu contextuel
  void _onLongPress() {
    _scaleController.reverse();
    setState(() => _isPressed = false);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.green.shade50,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _buildQuickActionsSheet(ctx),
    );
  }

  Widget _buildQuickActionsSheet(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            dino.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade100,
              child: Icon(Icons.visibility, color: Colors.blue.shade700),
            ),
            title: const Text('Voir les détails'),
            onTap: () {
              Navigator.pop(ctx);
              Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      DinosaurDetailPage(dino: dino),
                  transitionsBuilder: (context, animation, secondaryAnimation, child) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.1),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOut,
                        )),
                        child: child,
                      ),
                    );
                  },
                  transitionDuration: const Duration(milliseconds: 400),
                ),
              );
            },
          ),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.orange.shade100,
              child: Icon(Icons.edit, color: Colors.orange.shade700),
            ),
            title: const Text('Modifier'),
            onTap: () async {
              Navigator.pop(ctx);
              final updated = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => EditDinosaurPage(dino: dino)),
              );
              if (updated == true) {
                onEdited?.call();
              }
            },
          ),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.red.shade100,
              child: Icon(Icons.delete, color: Colors.red.shade700),
            ),
            title: const Text('Supprimer'),
            onTap: () async {
              Navigator.pop(ctx);
              if (dino.id == null) return;
              final confirm = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Supprimer le dinosaure'),
                  content: Text('Voulez-vous vraiment supprimer "${dino.name}" ?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(c, true),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text('Supprimer'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                try {
                  await DinoApi.deleteDinosaur(dino.id!);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Dinosaure supprimé')),
                    );
                    onDeleted?.call();
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Erreur suppression: $e')),
                    );
                  }
                }
              }
            },
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  bool _isNetworkPath(String? p) {
    if (p == null) return false;
    final trimmed = p.trim();
    final uri = Uri.tryParse(trimmed);
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final path = dino.imagePath.trim();
    final isNet = _isNetworkPath(path);

    final imageWidget = Hero(
      tag: 'dino_${dino.id}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 90,
          height: 90,
          color: Colors.green.shade100,
          child: isNet
              ? Image.network(path, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image))
              : Image.asset(path.isEmpty ? 'assets/images/LogoJurassicDex.png' : path,
              fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported)),
        ),
      ),
    );

    // GestureDetector pour gérer tap, long press et animation de scale
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: () {
        // Navigation avec animation personnalisée (effet slide + fade)
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                DinosaurDetailPage(dino: dino),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.05, 0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  )),
                  child: child,
                ),
              );
            },
            transitionDuration: const Duration(milliseconds: 350),
          ),
        );
      },
      onLongPress: _onLongPress,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Card(
          elevation: _isPressed ? 2 : 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          color: Colors.green.shade500,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
            children: [
              imageWidget,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dino.name.isEmpty ? 'Dinosaure' : dino.name,
                        style: textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    if (dino.era.isNotEmpty)
                      Text(dino.era,
                          style: textTheme.bodySmall?.copyWith(color: Colors.yellow.shade200),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        _ChipStat(label: 'Taille', value: '${dino.heightMeters.toStringAsFixed(1)} m'),
                        _ChipStat(label: 'Longueur', value: '${dino.lengthMeters.toStringAsFixed(1)} m'),
                        _ChipStat(label: 'Poids', value: '${dino.weight.toStringAsFixed(1)} kg'),
                      ],
                    ),
                  ],
                ),
              ),
              _CircleIcon(icon: Icons.edit, color: Colors.blueAccent, onTap: () async {
                final updated = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => EditDinosaurPage(dino: dino)),
                );
                if (updated == true) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dinosaure modifié')));
                  onEdited?.call();
                }
              }),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _ChipStat extends StatelessWidget {
  final String label;
  final String value;
  const _ChipStat({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Chip(
      backgroundColor: Colors.green.shade100,
      label: Text('$label: $value', style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class _CircleIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _CircleIcon({required this.icon, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: CircleAvatar(
        backgroundColor: color,
        radius: 18,
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}
