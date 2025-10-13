import 'package:flutter/material.dart';
import '../../../utils/constants.dart';

class ClassDetailScreen extends StatefulWidget {
  final Map<String, dynamic> classData;
  const ClassDetailScreen({super.key, required this.classData});

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  // Variables de estado
  dynamic _selectedTopic;
  Future<List<Map<String, dynamic>>>? _topicsFuture;
  Future<List<Map<String, dynamic>>>? _levelsForTopicFuture;
  // Guardamos los IDs de los niveles que ya están activos para esta clase
  Set<int> _activeLevelIds = {};

  @override
  void initState() {
    super.initState();
    // Cargamos los temas disponibles y los niveles ya activos para la clase
    _topicsFuture = _fetchTopics();
    _fetchActiveLevels();
  }

  // Obtiene todos los temas de la biblioteca
  Future<List<Map<String, dynamic>>> _fetchTopics() async {
    return await supabase.from('library_topics').select();
  }

  // Obtiene los niveles que ya están seleccionados para esta clase
  Future<void> _fetchActiveLevels() async {
    final response = await supabase
        .from('class_levels')
        .select('level_id')
        .eq('class_id', widget.classData['id']);
    
    if (mounted) {
      setState(() {
        _activeLevelIds = response.map<int>((row) => row['level_id'] as int).toSet();
      });
    }
  }

  // Obtiene los niveles de la biblioteca para un tema específico
  void _fetchLevelsForTopic(int topicId) {
    setState(() {
      _levelsForTopicFuture = supabase
          .from('library_levels')
          .select()
          .eq('topic_id', topicId);
    });
  }

  // Activa o desactiva un nivel para la clase
  Future<void> _toggleLevel(int levelId, bool isActive) async {
    try {
      if (isActive) {
        // Si el checkbox se activa, insertamos el registro en la tabla de unión
        await supabase.from('class_levels').insert({
          'class_id': widget.classData['id'],
          'level_id': levelId,
        });
        setState(() {
          _activeLevelIds.add(levelId);
        });
      } else {
        // Si se desactiva, lo eliminamos
        await supabase
            .from('class_levels')
            .delete()
            .match({'class_id': widget.classData['id'], 'level_id': levelId});
        setState(() {
          _activeLevelIds.remove(levelId);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al actualizar el nivel: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.classData['class_name'])),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Selector de Temas
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _topicsFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final topics = snapshot.data!;
                return DropdownButtonFormField<dynamic>(
                  value: _selectedTopic,
                  hint: const Text('Selecciona un tema para configurar'),
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                  items: topics.map((topic) {
                    return DropdownMenuItem(
                      value: topic,
                      child: Text(topic['name']),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedTopic = value;
                      });
                      _fetchLevelsForTopic(value['id']);
                    }
                  },
                );
              },
            ),
            const Divider(height: 30),

            // 2. Lista de Niveles del Tema Seleccionado
            Text('Niveles Disponibles', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Expanded(
              child: _selectedTopic == null
                  ? const Center(child: Text('Por favor, selecciona un tema.'))
                  : FutureBuilder<List<Map<String, dynamic>>>(
                      future: _levelsForTopicFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError || !snapshot.hasData) {
                          return const Center(child: Text('No se pudieron cargar los niveles.'));
                        }
                        final levels = snapshot.data!;
                        return ListView.builder(
                          itemCount: levels.length,
                          itemBuilder: (context, index) {
                            final level = levels[index];
                            final levelId = level['id'] as int;
                            final isEnabled = _activeLevelIds.contains(levelId);

                            return Card(
                              child: CheckboxListTile(
                                title: Text(level['title']),
                                subtitle: Text(level['difficulty']),
                                value: isEnabled,
                                onChanged: (bool? newValue) {
                                  if (newValue != null) {
                                    _toggleLevel(levelId, newValue);
                                  }
                                },
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

