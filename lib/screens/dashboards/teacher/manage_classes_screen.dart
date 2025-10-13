import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';
import '../../../utils/constants.dart';
import 'class_detail_screen.dart'; // <-- 1. Importamos la nueva pantalla

class ManageClassesScreen extends StatefulWidget {
  const ManageClassesScreen({super.key});

  @override
  State<ManageClassesScreen> createState() => _ManageClassesScreenState();
}

class _ManageClassesScreenState extends State<ManageClassesScreen> {
  Future<List<Map<String, dynamic>>>? _classesFuture;
  final _classNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _classesFuture = _fetchClasses();
  }

  Future<List<Map<String, dynamic>>> _fetchClasses() async {
    final userId = supabase.auth.currentUser!.id;
    final response = await supabase
        .from('classes')
        .select()
        .eq('teacher_id', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  String _generateClassCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(Iterable.generate(
        6, (_) => chars.codeUnitAt(random.nextInt(chars.length))));
  }

  Future<void> _createClass() async {
    if (_classNameController.text.isEmpty) return;

    final newCode = _generateClassCode();
    try {
      await supabase.from('classes').insert({
        'teacher_id': supabase.auth.currentUser!.id,
        'class_name': _classNameController.text.trim(),
        'class_code': newCode,
      });

      _classNameController.clear();
      Navigator.of(context).pop(); 

      setState(() {
        _classesFuture = _fetchClasses(); 
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Clase creada con éxito!')),
      );
    } catch (e) {
      if(mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al crear la clase: $e')),
        );
      }
    }
  }

  void _showCreateClassDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Crear Nueva Clase'),
          content: TextField(
            controller: _classNameController,
            decoration: const InputDecoration(labelText: 'Nombre de la clase'),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: _createClass,
              child: const Text('Crear'),
            ),
          ],
        );
      },
    );
  }
  
  @override
  void dispose() {
    _classNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis Clases')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _classesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final classes = snapshot.data!;
          if (classes.isEmpty) {
            return const Center(child: Text('Aún no has creado ninguna clase.'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _classesFuture = _fetchClasses();
              });
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: classes.length,
              itemBuilder: (context, index) {
                final aClass = classes[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    title: Text(aClass['class_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Código: ${aClass['class_code']}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy),
                      tooltip: 'Copiar código',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: aClass['class_code']));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('¡Código copiado al portapapeles!')),
                        );
                      },
                    ),
                    // 2. AÑADIMOS LA ACCIÓN AL TOCAR LA TARJETA
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => ClassDetailScreen(classData: aClass),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateClassDialog,
        icon: const Icon(Icons.add),
        label: const Text('Nueva Clase'),
      ),
    );
  }
}

