// Formulaire pour modifier un dinosaure existant
// Similaire à AddDinosaurPage mais pré-rempli avec les données existantes

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dinosaur.dart';
import 'DinoApi.dart';

class EditDinosaurPage extends StatefulWidget {
  final Dinosaur dino;
  const EditDinosaurPage({super.key, required this.dino});
  @override
  State<EditDinosaurPage> createState() => _EditDinosaurPageState();
}

class _EditDinosaurPageState extends State<EditDinosaurPage> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers initialisés dans initState avec les valeurs du dino
  late final TextEditingController _nameCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _lengthCtrl;
  late final TextEditingController _eraCtrl;
  late final TextEditingController _descCtrl;
  
  String _food = 'Meat';
  File? _pickedFile;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final d = widget.dino;
    
    // Pré-remplissage des champs
    _nameCtrl = TextEditingController(text: d.name);
    _heightCtrl = TextEditingController(text: d.heightMeters.toString());
    _weightCtrl = TextEditingController(text: d.weight.toString());
    _lengthCtrl = TextEditingController(text: d.lengthMeters.toString());
    _eraCtrl = TextEditingController(text: d.era);
    _descCtrl = TextEditingController(text: d.description);
    
    // Conversion du DietType en string pour le dropdown
    switch (d.diet) {
      case DietType.carnivore: _food = 'Meat'; break;
      case DietType.herbivore: _food = 'Herbivore'; break;
      case DietType.omnivore: _food = 'Omnivore'; break;
      case DietType.insectivore: _food = 'Insectivore'; break;
      case DietType.piscivore: _food = 'Piscivore'; break;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? xf = await picker.pickImage(source: source, imageQuality: 95);
      if (xf != null) setState(() => _pickedFile = File(xf.path));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.dino.id == null) return;
    
    setState(() => _submitting = true);
    try {
      final ok = await DinoApi.updateDinosaur(
        id: widget.dino.id!,
        name: _nameCtrl.text.trim(),
        height: double.parse(_heightCtrl.text.trim()),
        weight: double.parse(_weightCtrl.text.trim()),
        length: double.parse(_lengthCtrl.text.trim()),
        era: _eraCtrl.text.trim(),
        food: _food,
        description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        imageFilePath: _pickedFile?.path,
        currentImageFileName: widget.dino.imagePath.split('/').last,
      );
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mis à jour !')));
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: const Text('Modifier'),
        backgroundColor: Colors.green.shade900,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_nameCtrl, 'Nom'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _buildTextField(_heightCtrl, 'Taille (m)', number: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildTextField(_lengthCtrl, 'Longueur (m)', number: true)),
                ],
              ),
              const SizedBox(height: 12),
              _buildTextField(_weightCtrl, 'Poids (kg)', number: true),
              const SizedBox(height: 12),
              _buildTextField(_eraCtrl, 'Ère'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _food,
                items: const [
                  DropdownMenuItem(value: 'Meat', child: Text('Carnivore')),
                  DropdownMenuItem(value: 'Herbivore', child: Text('Herbivore')),
                  DropdownMenuItem(value: 'Omnivore', child: Text('Omnivore')),
                  DropdownMenuItem(value: 'Insectivore', child: Text('Insectivore')),
                  DropdownMenuItem(value: 'Piscivore', child: Text('Piscivore')),
                ],
                onChanged: (v) => setState(() => _food = v ?? 'Meat'),
                decoration: const InputDecoration(labelText: 'Régime'),
              ),
              const SizedBox(height: 12),
              TextFormField(controller: _descCtrl, decoration: const InputDecoration(labelText: 'Description'), maxLines: 4),
              const SizedBox(height: 16),
              _buildImagePicker(),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade800,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _submitting ? null : _submit,
                  label: _submitting ? const Text('Envoi...') : const Text('Enregistrer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, {bool number = false}) {
    return TextFormField(
      controller: ctrl,
      decoration: InputDecoration(labelText: label, filled: true, fillColor: Colors.white),
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
    );
  }

  Widget _buildImagePicker() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Nouvelle image (optionnel)', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              _circleBtn(Icons.photo_library, Colors.blueAccent, () => _pickImage(ImageSource.gallery)),
              const SizedBox(width: 12),
              _circleBtn(Icons.photo_camera, Colors.orangeAccent, () => _pickImage(ImageSource.camera)),
              const Spacer(),
              if (_pickedFile != null)
                _circleBtn(Icons.delete, Colors.redAccent, () => setState(() => _pickedFile = null)),
            ],
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
              child: _pickedFile == null
                  ? const Center(child: Text('Aucune nouvelle image'))
                  : Image.file(_pickedFile!, fit: BoxFit.cover),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: CircleAvatar(backgroundColor: color, radius: 22, child: Icon(icon, color: Colors.white)),
    );
  }
}
