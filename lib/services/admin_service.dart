import 'package:cloud_firestore/cloud_firestore.dart';

class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- HU-E3: GESTIONAR TARIFAS ---

  // 1. Obtener tarifas base actuales
  Future<Map<String, dynamic>> getBaseRates() async {
    final doc = await _db.collection('config').doc('rates').get();
    if (!doc.exists) {
      // Valores por defecto si no existe la config
      return {'escolar': 15, 'universitario': 25};
    }
    return doc.data() as Map<String, dynamic>;
  }

  // 2. Guardar nuevas tarifas base
  Future<void> updateBaseRates(double escolar, double universitario) async {
    await _db.collection('config').doc('rates').set({
      'escolar': escolar,
      'universitario': universitario,
    });
  }

  // 3. Aplicar tarifas a TODOS los tutores (Actualización Masiva)
  Future<void> applyRatesToAllTutors(double escolar, double universitario) async {
    final tutorsSnapshot = await _db.collection('users').where('role', isEqualTo: 'tutor').get();
    
    WriteBatch batch = _db.batch();

    for (var doc in tutorsSnapshot.docs) {
      String level = doc.data()['level'] ?? 'Escolar';
      double newRate = (level == 'Universitario') ? universitario : escolar;
      
      batch.update(doc.reference, {'hourlyRate': newRate});
    }

    await batch.commit();
  }

  // --- HU-E4: MÉTRICAS DE OCUPACIÓN ---

  // 4. Calcular métricas por tutor
  Future<List<Map<String, dynamic>>> getTutorMetrics() async {
    // A. Obtener todos los tutores
    final tutorsSnap = await _db.collection('users').where('role', isEqualTo: 'tutor').get();
    
    // B. Obtener todas las reservas
    final bookingsSnap = await _db.collection('bookings').get();

    List<Map<String, dynamic>> metrics = [];

    for (var tutorDoc in tutorsSnap.docs) {
      String tutorId = tutorDoc.id;
      String name = tutorDoc.data()['name'] ?? 'Sin Nombre';

      // Filtrar reservas para este tutor en memoria (para MVP está bien, en prod usar aggregation queries)
      final tutorBookings = bookingsSnap.docs.where((b) => b.data()['tutorId'] == tutorId).toList();
      
      int totalClasses = tutorBookings.length;
      
      // Calcular ganancias estimadas
      double totalEarnings = 0;
      for (var b in tutorBookings) {
        totalEarnings += (b.data()['price'] ?? 0);
      }

      metrics.add({
        'name': name,
        'totalClasses': totalClasses,
        'totalEarnings': totalEarnings,
        // Ocupación ficticia basada en clases (Ej: si > 5 clases = Alta demanda)
        'occupancyLevel': totalClasses > 5 ? 'Alta' : (totalClasses > 0 ? 'Media' : 'Baja'),
      });
    }

    // Ordenar por número de clases (mayor a menor)
    metrics.sort((a, b) => b['totalClasses'].compareTo(a['totalClasses']));

    return metrics;
  }
}