import 'package:flutter/material.dart';
import 'package:vow_web/Screen/login.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:vow_web/Screen/super_admin/super_admin_dashboard.dart';
import 'package:vow_web/widgets/sidebar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://khlfonsyuishrddqwvwp.supabase.co',
    anonKey: 'sb_publishable_XkU3eOF8kefa7qJwngUJJw_GqcnLLrl',
  );
  runApp(MyApp());
}

Future<String> getActiveManagerId() async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return '';

  final userData =
      await Supabase.instance.client
          .from('profiles')
          .select('id, role, manager_id')
          .eq('id', user.id)
          .single();

  if (userData['role'] == 'MANAJEMEN_WO') {
    return user.id;
  } else {
    return userData['manager_id'] ?? '';
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder:
          (context, child) => ResponsiveBreakpoints.builder(
            child: child!,
            breakpoints: [
              const Breakpoint(start: 0, end: 450, name: MOBILE),
              const Breakpoint(start: 451, end: 800, name: TABLET),
              const Breakpoint(start: 801, end: 1920, name: DESKTOP),
            ],
          ),
      title: 'Vow App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        textTheme: GoogleFonts.montserratTextTheme(),
      ),

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', 'US'), Locale('id', 'ID')],

      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  Future<String> _getUserRole(String userId) async {
    try {
      final response =
          await Supabase.instance.client
              .from('profiles')
              .select('role')
              .eq('id', userId)
              .single();

      return response['role'] as String;
    } catch (e) {
      debugPrint("Error fetching role: $e");
      return 'CLIENT';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final session = snapshot.data?.session;

        if (session != null) {
          return FutureBuilder<String>(
            future: _getUserRole(session.user.id),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              if (roleSnapshot.hasError) {
                Supabase.instance.client.auth.signOut();
                return const Login();
              }

              final userRole = roleSnapshot.data ?? 'CLIENT';

              if (userRole == 'SUPER_ADMIN') {
                return const SuperAdminDashboard();
              }

              return Sidebar(userRole: userRole);
            },
          );
        }

        return const Login();
      },
    );
  }
}
