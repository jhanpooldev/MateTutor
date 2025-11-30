import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'firebase_options.dart';

// --- IMPORTACIÓN DE PANTALLAS ---
// Asegúrate de que estos archivos existan en tus carpetas
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/student/home_student.dart';
import 'screens/tutor/home_tutor.dart';
import 'screens/admin/home_admin.dart';
import 'screens/manager/home_manager.dart'; // El archivo que creamos para el Gestor

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializamos Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const MateTutorApp());
}

class MateTutorApp extends StatelessWidget {
  const MateTutorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MateTutor',
      debugShowCheckedModeBanner: false,
      
      // Tema Visual Global
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5), // Indigo MateTutor
          secondary: const Color(0xFF10B981), // Verde Éxito
        ),
        textTheme: GoogleFonts.interTextTheme(),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[100],
        ),
      ),
      
      // La app arranca decidiendo si mostrar Login o buscar el Rol
      home: const AuthWrapper(),
    );
  }
}

// --- CLASE 1: DETECTA SI ESTÁ LOGUEADO ---
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Estado: Esperando conexión con Firebase...
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        // Estado: Usuario Logueado -> Pasamos a chequear su Rol
        if (snapshot.hasData) {
          return const RoleCheckScreen(); 
        }

        // Estado: No Logueado -> Pantalla de Login
        return const LoginScreen(); 
      },
    );
  }
}

// --- CLASE 2: DETECTA EL ROL Y REDIRIGE ---
class RoleCheckScreen extends StatelessWidget {
  const RoleCheckScreen({super.key});
  
  @override
  Widget build(BuildContext context) {
    final AuthService authService = AuthService();

    return FutureBuilder<String?>(
      future: authService.getUserRole(), // Consulta a Firestore
      builder: (context, snapshot) {
        // 1. Cargando...
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 10),
                  Text("Verificando perfil..."),
                ],
              ),
            ),
          );
        }
        
        // 2. Error al leer base de datos
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 50, color: Colors.red),
                  const SizedBox(height: 10),
                  Text("Error: ${snapshot.error}"),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => AuthService().signOut(), 
                    child: const Text("Cerrar Sesión e Intentar de nuevo")
                  )
                ],
              )
            )
          );
        }

        final role = snapshot.data;
        
        // --- DEBUG: MIRA ESTO EN LA CONSOLA (RUN) ---
        print("🔍 MateTutor Debug: Rol encontrado en Firestore -> '$role'"); 

        // 3. Redirección según Rol
        if (role == 'admin') {
          return const HomeAdmin(); // HU-E3
        } else if (role == 'gestor') {
          return const HomeManager(); // HU-E4
        } else if (role == 'tutor') {
           return const HomeTutor(); // HU-E1, HU-E2
        } else {
           // Si es 'student', null, o cualquier otra cosa, lo mandamos al home de estudiante
           return const HomeStudent(); // HU-C1, HU-C2, HU-C3, HU-C4
        }
      },
    );
  }
}