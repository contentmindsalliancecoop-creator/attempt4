import 'package:flutter/material.dart';
import '../../../utils/constants.dart';
import 'edit_level_screen.dart'; // Importamos la pantalla para crear/editar niveles

class TopicDetailScreen extends StatefulWidget {
  final Map<String, dynamic> topic;
  const TopicDetailScreen({super.key, required this.topic});

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  late Future<List<Map<String, dynamic>>> _levelsFuture;

  @override
  void initState() {
    super.initState();
    _levelsFuture = _fetchLevels();
  }

  // Obtiene los niveles de la biblioteca para este tema
  Future<List<Map<String, dynamic>>> _fetchLevels() async {
    return await supabase
        .from('library_levels')
        .select()
        .eq('topic_id', widget.topic['id'])
        .order('title');
  }

  // Refresca la lista de niveles (útil después de crear o editar)
  void _refreshLevels() {
    setState(() {
      _levelsFuture = _fetchLevels();
    });
  }

  // Elimina un nivel de la base de datos
  Future<void> _deleteLevel(int levelId) async {
    try {
      await supabase.from('library_levels').delete().eq('id', levelId);
      _refreshLevels();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nivel eliminado con éxito')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al eliminar el nivel: $e')));
      }
    }
  }

  // Muestra un diálogo de confirmación antes de borrar un nivel
  void _showDeleteLevelConfirmation(int levelId, String levelTitle) {
    showDialog(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Confirmar Eliminación'),
              content:
                  Text('¿Estás seguro de que quieres eliminar el nivel "$levelTitle"?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancelar')),
                TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    onPressed: () {
                      Navigator.of(context).pop();
                      _deleteLevel(levelId);
                    },
                    child: const Text('Eliminar')),
              ],
            ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.topic['name'])),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _levelsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final levels = snapshot.data!;
          if (levels.isEmpty) {
            return const Center(
                child: Text('No hay niveles para este tema. ¡Crea uno!'));
          }
          return ListView.builder(
            itemCount: levels.length,
            itemBuilder: (context, index) {
              final level = levels[index];
              return ListTile(
                title: Text(level['title']),
                subtitle: Text(level['difficulty'] ?? 'Sin dificultad'),
                trailing: PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Editar')),
                    const PopupMenuItem(
                        value: 'delete', child: Text('Eliminar')),
                  ],
                  onSelected: (value) {
                    if (value == 'edit') {
                      Navigator.of(context)
                          .push(MaterialPageRoute(
                              builder: (context) => EditLevelScreen(
                                  topicId: widget.topic['id'],
                                  levelData: level)))
                          .then((_) => _refreshLevels());
                    } else if (value == 'delete') {
                      _showDeleteLevelConfirmation(
                          level['id'], level['title']);
                    }
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(
                builder: (context) =>
                    EditLevelScreen(topicId: widget.topic['id'])))
            .then((_) => _refreshLevels()),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Nivel'),
      ),
    );
  }
}

