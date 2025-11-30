import 'package:flutter/material.dart'; // Para los colores
import 'package:cloud_firestore/cloud_firestore.dart';

class GestorService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- HU-E4: OBTENER MÉTRICAS DE OCUPACIÓN ---
  Future<List<Map<String, dynamic>>> getTutorMetrics() async {
    try {
      // 1. Traer todos los tutores y reservas
      final tutorsSnap = await _db.collection('users').where('role', isEqualTo: 'tutor').get();
      final bookingsSnap = await _db.collection('bookings').get();

      List<Map<String, dynamic>> metrics = [];

      for (var tutorDoc in tutorsSnap.docs) {
        String tutorId = tutorDoc.id;
        String name = tutorDoc.data()['name'] ?? 'Sin Nombre';
        
        // 2. Filtrar reservas de este tutor específico
        final tutorBookings = bookingsSnap.docs.where((b) => b.data()['tutorId'] == tutorId).toList();
        
        int totalClasses = tutorBookings.length;
        
        // 3. Calcular ingresos y clases completadas
        double totalEarnings = 0;
        int completedClasses = 0;
        
        for (var b in tutorBookings) {
          final data = b.data();
          totalEarnings += (data['price'] ?? 0);
          if (data['status'] == 'completada') completedClasses++;
        }

        // 4. Calcular nivel de ocupación (Regla de Negocio)
        String occupancyLabel;
        Color statusColor;
        
        if (totalClasses >= 10) {
          occupancyLabel = "Alta Demanda 🔥";
          statusColor = const Color(0xFF10B981); // Verde
        } else if (totalClasses >= 3) {
          occupancyLabel = "Actividad Media 👍";
          statusColor = const Color(0xFFF59E0B); // Ámbar
        } else {
          occupancyLabel = "Baja Actividad ❄️";
          statusColor = const Color(0xFFEF4444); // Rojo
        }

        metrics.add({
          'name': name,
          'totalClasses': totalClasses,
          'completedClasses': completedClasses,
          'totalEarnings': totalEarnings,
          'occupancyLabel': occupancyLabel,
          'statusColor': statusColor,
        });
      }

      // 5. Ordenar por mayor número de clases
      metrics.sort((a, b) => b['totalClasses'].compareTo(a['totalClasses']));

      return metrics;
    } catch (e) {
      debugPrint("Error calculando métricas: $e");
      return [];
    }
  }
}