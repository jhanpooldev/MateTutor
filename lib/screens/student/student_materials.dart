import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class StudentMaterials extends StatelessWidget {
  const StudentMaterials({super.key});

  Future<void> _launchURL(BuildContext context, String? url) async {
    if (url == null || url.isEmpty) return;
    final Uri uri = Uri.parse(url);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) throw 'Error';
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No se pudo abrir el enlace")));
    }
  }

  // --- LÓGICA: ENTREGAR TAREA ---
  Future<void> _submitHomework(BuildContext context, String bookingId) async {
    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'homeworkStatus': 'submitted', // Estado que leerá el profesor
        'submittedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("¡Tarea marcada como entregada! El profe será notificado."), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text("Mis Materiales y Tareas"), backgroundColor: Colors.indigo, foregroundColor: Colors.white),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings').where('studentId', isEqualTo: user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          // Filtramos solo las que tienen material o tarea asignada
          final docs = snapshot.data?.docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return (data['materialUrl']?.toString().isNotEmpty ?? false) || (data['homeworkUrl']?.toString().isNotEmpty ?? false);
          }).toList() ?? [];

          if (docs.isEmpty) return const Center(child: Text("Aún no tienes materiales ni tareas."));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              
              final materialUrl = data['materialUrl']?.toString();
              final homeworkUrl = data['homeworkUrl']?.toString();
              final homeworkStatus = data['homeworkStatus']?.toString(); // 'submitted' o null
              final isSubmitted = homeworkStatus == 'submitted';

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['subject'] ?? 'Clase', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      Text("Profesor: ${data['tutorName']}", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                      const Divider(height: 20),
                      
                      Row(
                        children: [
                          // Botón Material
                          if (materialUrl != null && materialUrl.isNotEmpty)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _launchURL(context, materialUrl),
                                icon: const Icon(Icons.download, size: 18),
                                label: const Text("Material"),
                              ),
                            ),
                          if (materialUrl != null && homeworkUrl != null) const SizedBox(width: 8),

                          // Sección Tarea
                          if (homeworkUrl != null && homeworkUrl.isNotEmpty)
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: () => _launchURL(context, homeworkUrl),
                                    icon: const Icon(Icons.assignment, size: 18),
                                    label: const Text("Ver Tarea"),
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade100, foregroundColor: Colors.orange.shade900),
                                  ),
                                  // Botón de Entregar (o estado Entregado)
                                  if (isSubmitted)
                                    Container(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [Icon(Icons.check_circle, color: Colors.green, size: 16), SizedBox(width: 4), Text("Entregada", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))],
                                      ),
                                    )
                                  else
                                    TextButton(
                                      onPressed: () => _submitHomework(context, doc.id),
                                      child: const Text("Marcar como Entregada"),
                                    )
                                ],
                              ),
                            ),
                        ],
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