import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class StudentProgress extends StatelessWidget {
  const StudentProgress({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Mi Progreso por Curso"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('studentId', isEqualTo: user?.uid)
            // QUITAMOS EL ORDERBY DE AQUÍ PARA EVITAR ERROR DE ÍNDICE
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
             return Center(child: Text("Error cargando datos: ${snapshot.error}"));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // OBTENEMOS Y ORDENAMOS LA LISTA MANUALMENTE AQUÍ
          final docs = snapshot.data?.docs ?? [];
          
          // Ordenar por fecha (más reciente primero) en el cliente
          docs.sort((a, b) {
            Timestamp tA = a['date'] ?? Timestamp.now();
            Timestamp tB = b['date'] ?? Timestamp.now();
            return tB.compareTo(tA); // Descendente
          });

          if (docs.isEmpty) {
            return const Center(child: Text("No hay historial de clases aún."));
          }

          // --- LÓGICA DE AGRUPACIÓN POR CURSO ---
          final Map<String, int> courseCounts = {};
          
          for (var doc in docs) {
            final subject = (doc['subject'] ?? 'Varios').toString();
            courseCounts[subject] = (courseCounts[subject] ?? 0) + 1;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. SECCIÓN DE PROGRESO
                const Text("Avance Académico", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                
                ...courseCounts.entries.map((entry) {
                  final progress = (entry.value / 10).clamp(0.0, 1.0); 
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 5)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Text("${entry.value} Clases", style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: progress,
                          backgroundColor: Colors.grey.shade200,
                          color: Colors.teal,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          progress >= 1.0 ? "¡Curso Completado!" : "En progreso...",
                          style: TextStyle(fontSize: 10, color: Colors.teal.shade700),
                        )
                      ],
                    ),
                  );
                }),

                const Divider(height: 40),

                // 2. SECCIÓN HISTORIAL DETALLADO
                const Text("Historial Completo", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final Timestamp? ts = data['date'] as Timestamp?;
                    final date = ts?.toDate() ?? DateTime.now();
                    final formattedDate = DateFormat('dd MMM yyyy - HH:mm').format(date);
                    final status = data['status'] ?? 'pendiente';

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: status == 'completada' ? Colors.teal.shade50 : Colors.grey.shade100,
                        child: Icon(
                          status == 'completada' ? Icons.check : Icons.access_time,
                          color: status == 'completada' ? Colors.teal : Colors.grey,
                          size: 20,
                        ),
                      ),
                      title: Text(data['subject'] ?? 'Clase'),
                      subtitle: Text("$formattedDate\nTutor: ${data['tutorName']}"),
                      isThreeLine: true,
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}