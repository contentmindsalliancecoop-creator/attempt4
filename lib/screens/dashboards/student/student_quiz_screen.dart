import 'package:flutter/material.dart';
import '../../../utils/constants.dart';

class StudentQuizScreen extends StatefulWidget {
  final Map<String, dynamic> levelData;
  const StudentQuizScreen({super.key, required this.levelData});

  @override
  State<StudentQuizScreen> createState() => _StudentQuizScreenState();
}

class _StudentQuizScreenState extends State<StudentQuizScreen> {
  int _currentQuestionIndex = 0;
  int _score = 0;
  late final List<dynamic> _questions;

  @override
  void initState() {
    super.initState();
    // Extraemos las preguntas del JSON
    _questions = widget.levelData['content']?['questions'] ?? [];
  }

  void _answerQuestion(int selectedOptionIndex) {
    final question = _questions[_currentQuestionIndex];
    if (selectedOptionIndex == question['correct_index']) {
      setState(() {
        _score++;
      });
    }

    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
      });
    } else {
      _endQuiz();
    }
  }

  Future<void> _endQuiz() async {
    try {
      final userId = supabase.auth.currentUser!.id;
      // Usamos 'upsert' para insertar o actualizar el progreso si ya existe.
      await supabase.from('student_progress').upsert({
        'student_id': userId,
        'level_id': widget.levelData['id'],
        'score': _score,
        'completed_at': DateTime.now().toIso8601String(),
      });
      
      // Muestra la pantalla de resultados
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('¡Nivel Completado!'),
          content: Text('Tu puntuación: $_score / ${_questions.length}'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Cierra el diálogo
                Navigator.of(context).pop(); // Vuelve a la lista de niveles
              },
              child: const Text('Volver'),
            )
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al guardar tu progreso: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.levelData['title'])),
        body: const Center(child: Text('Este nivel aún no tiene preguntas.')),
      );
    }

    final currentQuestion = _questions[_currentQuestionIndex];
    final List<String> options = List<String>.from(currentQuestion['options'] ?? []);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.levelData['title']),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6.0),
          child: LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / _questions.length,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pregunta ${_currentQuestionIndex + 1} de ${_questions.length}', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            if (currentQuestion['image_url'] != null)
              Image.network(currentQuestion['image_url'], height: 150),
            const SizedBox(height: 20),
            Text(currentQuestion['text'] ?? '', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 30),
            ...List.generate(options.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: ElevatedButton(
                  onPressed: () => _answerQuestion(index),
                  child: Text(options[index]),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
