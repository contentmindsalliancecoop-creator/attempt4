import 'package:flutter/material.dart';
import '../../../utils/constants.dart';
import 'topic_detail_screen.dart';

class ManageTopicsScreen extends StatefulWidget {
  const ManageTopicsScreen({super.key});

  @override
  State<ManageTopicsScreen> createState() => _ManageTopicsScreenState();
}

class _ManageTopicsScreenState extends State<ManageTopicsScreen> {
  late Future<List<Map<String, dynamic>>> _topicsFuture;
  final _topicNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _topicsFuture = _fetchTopics();
  }

  Future<List<Map<String, dynamic>>> _fetchTopics() async {
    return await supabase.from('library_topics').select().order('name');
  }

  void _refreshTopics() {
    // Esta función no necesita `mounted` check si se llama correctamente
    setState(() {
      _topicsFuture = _fetchTopics();
    });
  }

  Future<void> _createTopic() async {
    if (_topicNameController.text.isEmpty) return;
    try {
      await supabase.from('library_topics').insert({'name': _topicNameController.text.trim()});
      _topicNameController.clear();
      if(mounted) Navigator.of(context).pop();
      _refreshTopics();
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al crear el tema: $e')));
    }
  }

  Future<void> _deleteTopic(int topicId) async {
    try {
      await supabase.from('library_topics').delete().eq('id', topicId);
      _refreshTopics();
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tema eliminado con éxito')));
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al eliminar el tema: $e')));
    }
  }

  void _showCreateTopicDialog() {
    _topicNameController.clear();
    showDialog(context: context, builder: (context) => 
      AlertDialog(
        title: const Text('Crear Nuevo Tema'),
        content: TextField(controller: _topicNameController, decoration: const InputDecoration(labelText: 'Nombre del Tema'), autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          ElevatedButton(onPressed: _createTopic, child: const Text('Crear')),
        ],
      )
    );
  }

  void _showDeleteTopicConfirmation(int topicId, String topicName) {
    showDialog(context: context, builder: (context) => 
      AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: Text('¿Estás seguro de que quieres eliminar el tema "$topicName"? Todos los niveles asociados también serán eliminados. Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              Navigator.of(context).pop();
              _deleteTopic(topicId);
            }, 
            child: const Text('Eliminar')
          ),
        ],
      )
    );
  }

  @override
  void dispose(){
    _topicNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Biblioteca de Temas')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _topicsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final topics = snapshot.data!;
          if (topics.isEmpty) {
            return const Center(child: Text('Aún no has creado temas.'));
          }
          return RefreshIndicator(
            onRefresh: () async => _refreshTopics(),
            child: ListView.builder(
              itemCount: topics.length,
              itemBuilder: (context, index) {
                final topic = topics[index];
                return ListTile(
                  title: Text(topic['name']),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => _showDeleteTopicConfirmation(topic['id'], topic['name']),
                  ),
                  // --- ESTA ES LA CORRECCIÓN ---
                  onTap: () async { // 1. Hacemos la función asíncrona
                    // 2. Esperamos a que el usuario vuelva de la pantalla de detalle
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => TopicDetailScreen(topic: topic))
                    );
                    // 3. Una vez que ha vuelto, refrescamos la lista de forma segura
                    _refreshTopics();
                  },
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateTopicDialog,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Tema'),
      ),
    );
  }
}

