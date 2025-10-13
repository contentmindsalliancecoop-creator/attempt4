import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/settings_data.dart';
import 'auth/login_screen.dart';
import 'dashboards/student_dashboard.dart';
import 'dashboards/teacher_dashboard.dart';
import 'dashboards/parent_dashboard.dart';
import 'dashboards/admin/admin_dashboard.dart';

class SplashScreen extends StatefulWidget {
  final SettingsData settings;
  final Function(SettingsData) onSettingsChanged;

  const SplashScreen({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _redirect();
  }

  Future<void> _redirect() async {
    await Future.delayed(Duration.zero);
    if (!mounted) return;

    final session = supabase.auth.currentSession;
    if (session == null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => LoginScreen(
            settings: widget.settings,
            onSettingsChanged: widget.onSettingsChanged,
          ),
        ),
      );
    } else {
      try {
        final userId = session.user.id;
        final response = await supabase.from('profiles').select('role').eq('id', userId).single();
        final userRole = response['role'];
        
        // El 'switch' ahora reconocerá 'AdminDashboard' sin problemas
        switch (userRole) {
          case 'admin':
            Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context) => AdminDashboard(settings: widget.settings, onSettingsChanged: widget.onSettingsChanged)));
            break;
          case 'teacher':
            Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context) => TeacherDashboard(settings: widget.settings, onSettingsChanged: widget.onSettingsChanged)));
            break;
          case 'parent':
            Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context) => ParentDashboard(settings: widget.settings, onSettingsChanged: widget.onSettingsChanged)));
            break;
          case 'student':
          default:
            Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context) => StudentDashboard(settings: widget.settings, onSettingsChanged: widget.onSettingsChanged)));
            break;
        }
      } catch (e) {
        await supabase.auth.signOut();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => LoginScreen(settings: widget.settings, onSettingsChanged: widget.onSettingsChanged)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

