import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class StudentHistory extends StatelessWidget {
  const StudentHistory({super.key});

  // --- LÓGICA: CALIFICAR TUTOR ---
  void _showRatingDialog(BuildContext context, String bookingId, String tutorId, String tutorName) {
    int stars = 5; // Valor por defecto

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text("Calificar a $tutorName"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("¿Qué tal estuvo la clase?"),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(
                        index < stars ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 32,
                      ),
                      onPressed: () => setStateDialog(() => stars = index + 1),
                    );
                  }),
                ),
                Text("$stars Estrellas", style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context); // Cerrar diálogo
                  await _submitRating(context, bookingId, tutorId, stars);
                },
                child: const Text("Enviar Reseña"),
              )
            ],
          );
        },
      ),
    );
  }

  Future<void> _submitRating(BuildContext context, String bookingId, String tutorId, int stars) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final tutorRef = firestore.collection('users').doc(tutorId);

      // Usamos una transacción para asegurar que el promedio matemático sea exacto
      await firestore.runTransaction((transaction) async {
        final tutorDoc = await transaction.get(tutorRef);
        if (!tutorDoc.exists) return;

        final currentRating = (tutorDoc.data()?['rating'] ?? 5.0).toDouble();
        final reviewCount = (tutorDoc.data()?['reviewCount'] ?? 0).toInt();

        // Fórmula de promedio móvil: ((PromedioActual * N) + NuevaNota) / (N + 1)
        final newCount = reviewCount + 1;
        final newRating = ((currentRating * reviewCount) + stars) / newCount;

        // 1. Actualizar perfil del tutor
        transaction.update(tutorRef, {
          'rating': newRating,
          'reviewCount': newCount,
        });

        // 2. Marcar reserva como calificada para que no vote de nuevo
        final bookingRef = firestore.collection('bookings').doc(bookingId);
        transaction.update(bookingRef, {'rated': true, 'ratingValue': stars});
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("¡Gracias por tu opinión!"), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text("Historial de Clases"), backgroundColor: Colors.teal, foregroundColor: Colors.white),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('studentId', isEqualTo: user?.uid)
            // Quitamos orderBy para evitar error de índice
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          // Ordenamos manualmente por fecha descendente
          final docs = snapshot.data!.docs;
          docs.sort((a, b) {
            Timestamp tA = a['date'] ?? Timestamp.now();
            Timestamp tB = b['date'] ?? Timestamp.now();
            return tB.compareTo(tA);
          });

          if (docs.isEmpty) return const Center(child: Text("No hay historial."));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              
              final Timestamp? ts = data['date'] as Timestamp?;
              final date = ts?.toDate() ?? DateTime.now();
              final formattedDate = DateFormat('dd MMM - HH:mm').format(date);
              
              final bool isRated = data['rated'] == true;
              final bool isCompleted = data['status'] == 'completada';

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: isCompleted ? Colors.teal.shade50 : Colors.grey.shade100,
                          child: Icon(isCompleted ? Icons.check : Icons.schedule, color: isCompleted ? Colors.teal : Colors.grey),
                        ),
                        title: Text(data['subject'] ?? 'Clase'),
                        subtitle: Text("$formattedDate\nTutor: ${data['tutorName']}"),
                        trailing: isRated 
                          ? const Icon(Icons.star, color: Colors.amber) // Ya votó
                          : null,
                      ),
                      // BOTÓN DE CALIFICAR (Solo si terminó y no ha votado)
                      if (isCompleted && !isRated)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showRatingDialog(context, doc.id, data['tutorId'], data['tutorName']),
                            icon: const Icon(Icons.star_outline, color: Colors.amber),
                            label: const Text("Calificar Tutor", style: TextStyle(color: Colors.black87)),
                            style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.amber)),
                          ),
                        )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}