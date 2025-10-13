import 'package:flutter/material.dart';
import '../../models/settings_data.dart';
import '../../utils/constants.dart';
import '../profile_screen.dart';
import '../settings_screen.dart';
import '../splash_screen.dart';
import 'student/student_class_detail_screen.dart';

class StudentDashboard extends StatefulWidget {
  final SettingsData settings;
  final Function(SettingsData) onSettingsChanged;

  const StudentDashboard({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  late Future<List<Map<String, dynamic>>> _myClassesFuture;

  @override
  void initState() {
    super.initState();
    _myClassesFuture = _fetchMyClasses();
  }

  Future<List<Map<String, dynamic>>> _fetchMyClasses() async {
    final userId = supabase.auth.currentUser!.id;
    // Hacemos una consulta anidada para obtener la información de las clases
    final response = await supabase
        .from('class_members')
        .select('classes(*, profiles!classes_teacher_id_fkey(full_name))')
        .eq('student_id', userId);
    return List<Map<String, dynamic>>.from(response);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Clases'),
        actions: [
          IconButton(icon: const Icon(Icons.person_outline), tooltip: 'Mi Perfil', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const ProfileScreen()))),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: 'Configuración', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => SettingsScreen(currentSettings: widget.settings, onSettingsChanged: widget.onSettingsChanged)))),
          IconButton(icon: const Icon(Icons.logout), tooltip: 'Cerrar Sesión', onPressed: () async {
            await supabase.auth.signOut();
            if (context.mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (context) => SplashScreen(settings: widget.settings, onSettingsChanged: widget.onSettingsChanged)), (route) => false);
          }),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _myClassesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error al cargar tus clases: ${snapshot.error}'));
          }
          final myClasses = snapshot.data!;
          if (myClasses.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(30.0),
                child: Text('Aún no te has unido a ninguna clase. Ve a tu perfil para añadir una con el código de tu profesor.', textAlign: TextAlign.center),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: myClasses.length,
            itemBuilder: (context, index) {
              final classData = myClasses[index]['classes'];
              final teacherName = classData['profiles']['full_name'] ?? 'N/A';
              
              return Card(
                margin: const EdgeInsets.only(bottom: 16.0),
                child: ListTile(
                  leading: const Icon(Icons.school_outlined, size: 40),
                  title: Text(classData['class_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Profesor: $teacherName'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (context) => StudentClassDetailScreen(classData: classData),
                    ));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

