import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/constants.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  String? _userRole;

  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _classCodeController = TextEditingController();

  // Futuro para cargar las clases del estudiante
  late Future<List<Map<String, dynamic>>> _myClassesFuture;

  @override
  void initState() {
    super.initState();
    _loadProfileAndClasses();
  }

  Future<void> _loadProfileAndClasses() async {
    setState(() => _isLoading = true);
    try {
      final userId = supabase.auth.currentUser!.id;
      final data = await supabase.from('profiles').select('username, full_name, role').eq('id', userId).single();

      _usernameController.text = (data['username'] as String?) ?? '';
      _fullNameController.text = (data['full_name'] as String?) ?? '';
      _userRole = data['role'];

      // Si el usuario es un estudiante, cargamos sus clases
      if (_userRole == 'student') {
        _myClassesFuture = _fetchMyClasses(userId);
      }
    } catch (error) {
      if (mounted) _showErrorSnackBar('No se pudo cargar el perfil');
    }
    setState(() => _isLoading = false);
  }

  Future<List<Map<String, dynamic>>> _fetchMyClasses(String userId) async {
    // Consulta compleja para obtener los nombres de las clases a las que pertenece el estudiante
    final response = await supabase
        .from('class_members')
        .select('classes(class_name, class_code)')
        .eq('student_id', userId);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final userId = supabase.auth.currentUser!.id;
      await supabase.from('profiles').update({
        'username': _usernameController.text.trim(),
        'full_name': _fullNameController.text.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil actualizado')));
    } catch (error) {
      if (mounted) _showErrorSnackBar('No se pudo actualizar el perfil');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _joinClass() async {
    final classCode = _classCodeController.text.trim();
    if (classCode.isEmpty) return;

    try {
      // 1. Buscamos la clase con el código proporcionado
      final classResponse = await supabase.from('classes').select('id').eq('class_code', classCode).maybeSingle();

      if (classResponse == null) {
        _showErrorSnackBar('Código de clase no válido o no encontrado.');
        return;
      }
      
      final classId = classResponse['id'];
      final userId = supabase.auth.currentUser!.id;

      // 2. Insertamos al estudiante en la tabla de miembros
      await supabase.from('class_members').insert({
        'class_id': classId,
        'student_id': userId,
      });

      if (mounted) {
        Navigator.of(context).pop(); // Cierra el diálogo
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Te has unido a la clase con éxito!')));
        // Recargamos la lista de clases
        setState(() {
          _myClassesFuture = _fetchMyClasses(userId);
        });
      }

    } catch (error) {
      if (mounted) {
        Navigator.of(context).pop();
        // El error '23505' es un duplicado, significa que ya está en la clase
        if (error is PostgrestException && error.code == '23505') {
          _showErrorSnackBar('Ya eres miembro de esta clase.');
        } else {
          _showErrorSnackBar('No se pudo unir a la clase.');
        }
      }
    }
  }

  void _showJoinClassDialog() {
    _classCodeController.clear();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Unirse a una Clase'),
          content: TextField(
            controller: _classCodeController,
            decoration: const InputDecoration(labelText: 'Código de la clase'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
            ElevatedButton(onPressed: _joinClass, child: const Text('Unirse')),
          ],
        );
      },
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Theme.of(context).colorScheme.error,
    ));
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _fullNameController.dispose();
    _classCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar Perfil')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      initialValue: supabase.auth.currentUser?.email ?? 'No disponible',
                      decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                      readOnly: true,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _usernameController,
                      decoration: const InputDecoration(labelText: 'Nombre de usuario', border: OutlineInputBorder()),
                      validator: (value) => (value == null || value.isEmpty) ? 'Este campo es obligatorio' : null,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _fullNameController,
                      decoration: const InputDecoration(labelText: 'Nombre Completo', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _updateProfile,
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                      child: Text(_isLoading ? 'Guardando...' : 'Actualizar Perfil'),
                    ),

                    // --- SECCIÓN DE CLASES (SOLO PARA ESTUDIANTES) ---
                    if (_userRole == 'student') ...[
                      const Divider(height: 40),
                      Text('Mis Clases', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 10),
                      FutureBuilder<List<Map<String, dynamic>>>(
                        future: _myClassesFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                            return const Center(child: Text('Aún no te has unido a ninguna clase.'));
                          }
                          final myClasses = snapshot.data!;
                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: myClasses.length,
                            itemBuilder: (context, index) {
                              final className = myClasses[index]['classes']['class_name'];
                              return Card(child: ListTile(title: Text(className)));
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Unirse a una Nueva Clase'),
                        onPressed: _showJoinClassDialog,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      )
                    ]
                  ],
                ),
              ),
            ),
    );
  }
}

