import 'package:flutter/material.dart';
import '../../../utils/constants.dart';
import 'student_quiz_screen.dart';

class StudentClassDetailScreen extends StatefulWidget {
  final Map<String, dynamic> classData;
  const StudentClassDetailScreen({super.key, required this.classData});

  @override
  State<StudentClassDetailScreen> createState() => _StudentClassDetailScreenState();
}

class _StudentClassDetailScreenState extends State<StudentClassDetailScreen> {
  // Usamos una variable normal en lugar de 'late' para poder refrescarla
  Future<Map<String, List<Map<String, dynamic>>>>? _topicsAndLevelsFuture;

  @override
  void initState() {
    super.initState();
    _topicsAndLevelsFuture = _fetchTopicsAndLevels();
  }

  Future<Map<String, List<Map<String, dynamic>>>> _fetchTopicsAndLevels() async {
    final userId = supabase.auth.currentUser!.id;

    // 1. Obtenemos los niveles activos para esta clase
    final levelsResponse = await supabase
        .from('class_levels')
        .select('library_levels!inner(*, library_topics!inner(name))')
        .eq('class_id', widget.classData['id'])
        .eq('is_active', true);
    
    // 2. Obtenemos todo el progreso del estudiante
    final progressResponse = await supabase
        .from('student_progress')
        .select('level_id, score')
        .eq('student_id', userId);

    // 3. Creamos un mapa para buscar fácilmente el puntaje de cada nivel
    final progressMap = {for (var item in progressResponse) item['level_id']: item['score']};

    // 4. Fusionamos los datos: añadimos el puntaje a cada nivel
    final levelsWithProgress = levelsResponse.map((row) {
      final level = row['library_levels'];
      level['score'] = progressMap[level['id']]; // Añadimos el puntaje si existe
      return level;
    }).toList();

    // 5. Agrupamos los niveles enriquecidos por tema
    final Map<String, List<Map<String, dynamic>>> groupedData = {};
    for (var level in levelsWithProgress) {
      final topicName = level['library_topics']['name'];
      if (!groupedData.containsKey(topicName)) {
        groupedData[topicName] = [];
      }
      groupedData[topicName]!.add(level);
    }
    return groupedData;
  }
  
  // Función para refrescar los datos
  void _refreshData() {
    setState(() {
      _topicsAndLevelsFuture = _fetchTopicsAndLevels();
    });
  }

  // Lógica que decide qué hacer al tocar un nivel
  void _onLevelTapped(Map<String, dynamic> level) {
    final hasCompleted = level['score'] != null;

    if (hasCompleted) {
      // Si ya lo completó, mostramos el diálogo de estado
      _showLevelStatusDialog(level);
    } else {
      // Si no, iniciamos el quiz directamente
      _startQuiz(level);
    }
  }

  // Inicia el quiz para un nivel
  void _startQuiz(Map<String, dynamic> level) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => StudentQuizScreen(levelData: level),
    )).then((_) => _refreshData()); // Refrescamos los datos al volver
  }
  
  // Reinicia el progreso de un nivel y luego inicia el quiz
  Future<void> _restartQuiz(Map<String, dynamic> level) async {
    try {
      // Borramos el progreso anterior de la base de datos
      await supabase
        .from('student_progress')
        .delete()
        .match({'student_id': supabase.auth.currentUser!.id, 'level_id': level['id']});
      
      if (mounted) {
        Navigator.of(context).pop(); // Cierra el diálogo
        _startQuiz(level); // Inicia el quiz
      }
    } catch (e) {
       if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al reiniciar: $e')));
      }
    }
  }

  // Muestra la pantalla de estado intermedio
  void _showLevelStatusDialog(Map<String, dynamic> level) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(level['title']),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dificultad: ${level['difficulty'] ?? 'N/A'}'),
              const SizedBox(height: 16),
              Text(
                'Última Puntuación: ${level['score']}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
            ElevatedButton(
              onPressed: () => _restartQuiz(level),
              child: const Text('Reiniciar Prueba'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.classData['class_name'])),
      body: FutureBuilder<Map<String, List<Map<String, dynamic>>>>(
        future: _topicsAndLevelsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error al cargar el contenido: ${snapshot.error}'));
          }
          final groupedData = snapshot.data!;
          if (groupedData.isEmpty) {
            return const Center(child: Text('El profesor aún no ha añadido niveles a esta clase.'));
          }

          final topics = groupedData.keys.toList();
          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: topics.length,
            itemBuilder: (context, index) {
              final topicName = topics[index];
              final levels = groupedData[topicName]!;
              return ExpansionTile(
                title: Text(topicName, style: Theme.of(context).textTheme.titleLarge),
                initiallyExpanded: true,
                children: levels.map((level) {
                  final bool hasCompleted = level['score'] != null;
                  return ListTile(
                    leading: hasCompleted
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : const Icon(Icons.radio_button_unchecked),
                    title: Text(level['title']),
                    subtitle: hasCompleted
                      ? Text('Completado - Puntaje: ${level['score']}')
                      : Text(level['difficulty']),
                    trailing: const Icon(Icons.play_circle_outline),
                    onTap: () => _onLevelTapped(level),
                  );
                }).toList(),
              );
            },
          );
        },
      ),
    );
  }
}

