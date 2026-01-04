
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'DinoApi.dart';

class AddDinosaurPage extends StatefulWidget {
  const AddDinosaurPage({super.key});
  @override
  State<AddDinosaurPage> createState() => _AddDinosaurPageState();
}

class _AddDinosaurPageState extends State<AddDinosaurPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _lengthCtrl = TextEditingController();
  final _eraCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _food = 'Meat';
  XFile? _pickedFile;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _lengthCtrl.dispose();
    _eraCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(source: source, imageQuality: 90);
      if (file != null) setState(() => _pickedFile = file);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur image : $e')));
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final ok = await DinoApi.createDinosaur(
        name: _nameCtrl.text.trim(),
        height: double.parse(_heightCtrl.text.trim()),
        weight: double.parse(_weightCtrl.text.trim()),
        length: double.parse(_lengthCtrl.text.trim()),
        era: _eraCtrl.text.trim(),
        food: _food,
        description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        imageFilePath: _pickedFile?.path,
      );
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dinosaure créé avec succès')));
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: const Text('Ajouter un dinosaure', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green.shade900,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_nameCtrl, 'Nom', validator: (v) => v!.trim().isEmpty ? 'Nom requis' : null),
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
              _buildTextField(_eraCtrl, 'Ère', validator: (v) => v!.trim().isEmpty ? 'Ère requise' : null),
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
              _buildImagePicker(text),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade800,
                  foregroundColor: Colors.black),
                  onPressed: _submitting ? null : _submit,
                  label: _submitting ? const Text('Envoi...') : const Text('Créer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, {bool number = false, String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      decoration: InputDecoration(labelText: label, filled: true, fillColor: Colors.white),
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      validator: validator ?? (v) => (v == null || v.trim().isEmpty) ? 'Champ requis' : null,
    );
  }

  Widget _buildImagePicker(TextTheme text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Image (optionnel)', style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              _circleButton(Icons.photo_library, Colors.blueAccent, () => _pickImage(ImageSource.gallery)),
              const SizedBox(width: 12),
              _circleButton(Icons.photo_camera, Colors.orangeAccent, () => _pickImage(ImageSource.camera)),
              const Spacer(),
              if (_pickedFile != null)
                _circleButton(Icons.delete, Colors.redAccent, () => setState(() => _pickedFile = null)),
            ],
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 16 / 9,
            child: DecoratedBox(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
              child: _pickedFile == null
                  ? const Center(child: Text('Aucune image sélectionnée'))
                  : Image.file(File(_pickedFile!.path), fit: BoxFit.cover),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleButton(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: CircleAvatar(backgroundColor: color, radius: 22, child: Icon(icon, color: Colors.white)),
    );
  }
}
