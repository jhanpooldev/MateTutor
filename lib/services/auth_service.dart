import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Obtener usuario actual
  User? get currentUser => _auth.currentUser;

  // Stream para escuchar cambios de estado
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // 1. INICIAR SESIÓN
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // 2. REGISTRARSE (Con Datos de Perfil Tutor)
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required String role, // 'student' o 'tutor'
    // --- NUEVOS CAMPOS OPCIONALES PARA TUTOR ---
    List<String>? subjects,
    String? level,
    double? hourlyRate,
  }) async {
    // A. Crear usuario en Authentication
    UserCredential cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    // Actualizar el nombre visible en FirebaseAuth (útil para el Home)
    await cred.user!.updateDisplayName(name);

    // B. Preparar datos para Firestore
    Map<String, dynamic> userData = {
      'uid': cred.user!.uid,
      'name': name,
      'email': email,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
      'photoUrl': '', // Foto vacía por defecto
    };

    // C. Si es Tutor, agregamos sus datos específicos
    if (role == 'tutor') {
      userData.addAll({
        'subjects': subjects ?? [],           // Lista de materias
        'level': level ?? 'Escolar',          // Nivel seleccionado
        'hourlyRate': hourlyRate ?? 15.0,     // Precio elegido
        'rating': 5.0,                        // Rating inicial perfecto
        'reviewCount': 0,
      });
    }

    // D. Guardar en Firestore
    await _firestore.collection('users').doc(cred.user!.uid).set(userData);
  }

  // 3. CERRAR SESIÓN
  Future<void> signOut() async {
    await _auth.signOut();
  }
  
  // 4. OBTENER ROL
  Future<String?> getUserRole() async {
    final user = currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      return doc.data()?['role'] as String?;
    }
    return null;
  }
}