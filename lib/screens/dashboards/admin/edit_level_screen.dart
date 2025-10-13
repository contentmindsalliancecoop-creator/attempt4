import 'package:flutter/material.dart';
import '../../../utils/constants.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

// Modelo simple para gestionar los datos y controladores de cada pregunta
class QuizQuestion {
  TextEditingController questionController = TextEditingController();
  List<TextEditingController> optionsControllers = List.generate(4, (_) => TextEditingController());
  int correctOptionIndex = 0;
  XFile? imageFile; // Para la nueva imagen seleccionada
  String? existingImageUrl; // Para la URL de la imagen que ya está en la base de datos

  // Constructor para inicializar una pregunta con datos existentes (al editar)
  QuizQuestion({
    String? text,
    List<String>? options,
    this.correctOptionIndex = 0,
    this.existingImageUrl,
  }) {
    questionController.text = text ?? '';
    if (options != null) {
      for (int i = 0; i < options.length && i < 4; i++) {
        optionsControllers[i].text = options[i];
      }
    }
  }
}

class EditLevelScreen extends StatefulWidget {
  final int topicId;
  final Map<String, dynamic>? levelData; // Si es null, creamos. Si tiene datos, editamos.

  const EditLevelScreen({super.key, required this.topicId, this.levelData});

  @override
  State<EditLevelScreen> createState() => _EditLevelScreenState();
}

class _EditLevelScreenState extends State<EditLevelScreen> {
  final _formKey = GlobalKey<FormState>();
  bool get _isEditing => widget.levelData != null;

  // Controladores para los datos generales del nivel
  final _titleController = TextEditingController();
  final _difficultyController = TextEditingController();

  // Lista dinámica que contendrá los datos de cada pregunta
  List<QuizQuestion> _questions = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      // Si estamos editando, llenamos los campos con los datos existentes
      _titleController.text = widget.levelData!['title'];
      _difficultyController.text = widget.levelData!['difficulty'] ?? '';
      
      final content = widget.levelData!['content'];
      if (content != null && content['questions'] != null) {
        final List questionData = content['questions'];
        _questions = questionData.map((q) => QuizQuestion(
          text: q['text'],
          options: List<String>.from(q['options']),
          correctOptionIndex: q['correct_index'] ?? 0,
          existingImageUrl: q['image_url'],
        )).toList();
      }
    } else {
      // Si estamos creando un nivel nuevo, empezamos con una pregunta vacía
      _addQuestion();
    }
  }

  void _addQuestion() {
    setState(() {
      _questions.add(QuizQuestion());
    });
  }

  void _removeQuestion(int index) {
    setState(() {
      _questions.removeAt(index);
    });
  }

  Future<void> _saveLevel() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      // 1. Prepara el JSON de las preguntas y sube las imágenes nuevas
      List<Map<String, dynamic>> questionsJson = [];
      for (var question in _questions) {
        String? imageUrl = question.existingImageUrl;
        // Si se seleccionó un archivo de imagen nuevo
        if (question.imageFile != null) {
          final file = File(question.imageFile!.path);
          final fileName = '${DateTime.now().millisecondsSinceEpoch}_${question.imageFile!.name}';
          // Sube la imagen a Supabase Storage en el bucket 'level_media'
          await supabase.storage.from('level_media').upload(fileName, file);
          // Obtiene la URL pública de la imagen recién subida
          imageUrl = supabase.storage.from('level_media').getPublicUrl(fileName);
        }

        questionsJson.add({
          'text': question.questionController.text,
          'options': question.optionsControllers.map((c) => c.text).toList(),
          'correct_index': question.correctOptionIndex,
          'image_url': imageUrl,
        });
      }

      final levelContent = {'questions': questionsJson};
      final dataToUpsert = {
        'topic_id': widget.topicId,
        'title': _titleController.text,
        'difficulty': _difficultyController.text,
        'content': levelContent,
      };

      // 2. Inserta o actualiza el nivel en la tabla 'library_levels'
      if (_isEditing) {
        await supabase.from('library_levels').update(dataToUpsert).eq('id', widget.levelData!['id']);
      } else {
        await supabase.from('library_levels').insert(dataToUpsert);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nivel guardado con éxito')));
        Navigator.of(context).pop();
      }

    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al guardar el nivel: $e')));
    }
    
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Editar Nivel' : 'Crear Nuevo Nivel')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(controller: _titleController, decoration: const InputDecoration(labelText: 'Título del Nivel', border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Campo requerido' : null),
              const SizedBox(height: 16),
              TextFormField(controller: _difficultyController, decoration: const InputDecoration(labelText: 'Dificultad (Ej: Fácil)', border: OutlineInputBorder())),
              const Divider(height: 30),

              // Título de la sección de preguntas
              Text('Preguntas del Nivel', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),

              // Lista dinámica de widgets para editar cada pregunta
              if (_questions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(child: Text('Añade tu primera pregunta.')),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _questions.length,
                  itemBuilder: (context, index) {
                    return _QuestionEditorCard(
                      key: ValueKey(_questions[index]), // Key para un manejo eficiente de la lista
                      question: _questions[index],
                      index: index,
                      onRemove: () => _removeQuestion(index),
                    );
                  },
                ),
              
              const SizedBox(height: 20),
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Añadir Pregunta'),
                onPressed: _addQuestion,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _saveLevel,
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
          child: Text(_isLoading ? 'Guardando...' : 'Guardar Nivel'),
        ),
      ),
    );
  }
}

// Widget auxiliar para editar una pregunta individual en una tarjeta
class _QuestionEditorCard extends StatefulWidget {
  final QuizQuestion question;
  final int index;
  final VoidCallback onRemove;

  const _QuestionEditorCard({required Key key, required this.question, required this.index, required this.onRemove}) : super(key: key);

  @override
  State<_QuestionEditorCard> createState() => __QuestionEditorCardState();
}

class __QuestionEditorCardState extends State<_QuestionEditorCard> {
  XFile? _imageFile;
  
  @override
  void initState() {
    super.initState();
    _imageFile = widget.question.imageFile;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pregunta ${widget.index + 1}', style: Theme.of(context).textTheme.titleLarge),
                IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), tooltip: 'Eliminar pregunta', onPressed: widget.onRemove),
              ],
            ),
            TextFormField(controller: widget.question.questionController, decoration: const InputDecoration(labelText: 'Texto de la pregunta'), validator: (v) => v!.isEmpty ? 'La pregunta no puede estar vacía' : null),
            const SizedBox(height: 16),
            const Text('Opciones de Respuesta (marca la correcta)', style: TextStyle(fontWeight: FontWeight.bold)),
            
            // Genera los 4 campos de opciones con sus radio buttons
            ...List.generate(4, (i) => Row(
              children: [
                Radio<int>(
                  value: i,
                  groupValue: widget.question.correctOptionIndex,
                  onChanged: (value) {
                    setState(() {
                      widget.question.correctOptionIndex = value!;
                    });
                  },
                ),
                Expanded(child: TextFormField(controller: widget.question.optionsControllers[i], decoration: InputDecoration(labelText: 'Opción ${i + 1}'), validator: (v) => v!.isEmpty ? 'Opción requerida' : null)),
              ],
            )),
            const SizedBox(height: 10),

            // Selector de imagen
            Row(
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Seleccionar Imagen'),
                  onPressed: () async {
                    final picker = ImagePicker();
                    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
                    setState(() {
                      _imageFile = file;
                      widget.question.imageFile = file;
                    });
                  },
                ),
                const Spacer(),
                // Muestra la imagen existente si no se ha seleccionado una nueva
                if (widget.question.existingImageUrl != null && _imageFile == null)
                  Image.network(widget.question.existingImageUrl!, width: 50, height: 50, fit: BoxFit.cover)
                // Muestra la nueva imagen seleccionada
                else if (_imageFile != null)
                  Image.file(File(_imageFile!.path), width: 50, height: 50, fit: BoxFit.cover),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

