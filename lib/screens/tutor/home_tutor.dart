import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../services/auth_service.dart';

class HomeTutor extends StatefulWidget {
  const HomeTutor({super.key});

  @override
  State<HomeTutor> createState() => _HomeTutorState();
}

class _HomeTutorState extends State<HomeTutor> {
  final user = FirebaseAuth.instance.currentUser;

  // --- DIÁLOGOS DE GESTIÓN (Funcionalidad) ---

  void _showLinkDialog(String bookingId, String? currentLink, String type, BuildContext context) {
    final TextEditingController linkController = TextEditingController(text: currentLink);
    final String title = type == 'materialUrl' ? "Material de Clase" : "Asignar Tarea";
    final IconData icon = type == 'materialUrl' ? Icons.menu_book : Icons.assignment;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [Icon(icon, color: Colors.indigo), const SizedBox(width: 10), Text(title)]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Pega el enlace (Drive, Docs, PDF) para el alumno:", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
            const SizedBox(height: 10),
            TextField(
              controller: linkController,
              decoration: InputDecoration(
                labelText: "URL del recurso",
                hintText: "https://...",
                filled: true,
                fillColor: Colors.grey[50],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.link),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              if (linkController.text.isNotEmpty) {
                await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
                  type: linkController.text.trim(),
                  'status': 'completada', // Auto-completar clase al subir recursos
                });
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$title actualizado"), backgroundColor: Colors.green));
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text("Guardar"),
          )
        ],
      ),
    );
  }

  void _showStudyPlanDialog(BuildContext context, String currentPlan) {
    final TextEditingController planController = TextEditingController(text: currentPlan);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Mi Plan de Estudios"),
        content: TextField(
          controller: planController,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: "Describe tu metodología...",
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('users').doc(user!.uid).update({'studyPlan': planController.text.trim()});
              if (mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
            child: const Text("Guardar"),
          )
        ],
      ),
    );
  }

  void _showAvailabilityDialog(BuildContext context) {
    int startHour = 8;
    int endHour = 17;
    List<int> selectedDays = [1, 2, 3, 4, 5];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text("Configurar Horario"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Días Laborales", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 4,
                    children: List.generate(7, (index) {
                      int day = index + 1;
                      bool isSelected = selectedDays.contains(day);
                      return ChoiceChip(
                        label: Text(['L', 'M', 'M', 'J', 'V', 'S', 'D'][index]),
                        selected: isSelected,
                        selectedColor: Colors.indigo,
                        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
                        onSelected: (val) {
                          setStateDialog(() {
                            val ? selectedDays.add(day) : selectedDays.remove(day);
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  const Text("Rango de Horas", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildTimeDropdown(startHour, (val) => setStateDialog(() => startHour = val!)),
                      const Text("a", style: TextStyle(fontWeight: FontWeight.bold)),
                      _buildTimeDropdown(endHour, (val) => setStateDialog(() => endHour = val!)),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
              ElevatedButton(
                onPressed: (startHour >= endHour || selectedDays.isEmpty) ? null : () async {
                  await FirebaseFirestore.instance.collection('users').doc(user!.uid).update({
                    'availStart': startHour, 'availEnd': endHour, 'availDays': selectedDays,
                  });
                  if (mounted) Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
                child: const Text("Guardar"),
              )
            ],
          );
        },
      ),
    );
  }

  Widget _buildTimeDropdown(int value, ValueChanged<int?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8)),
      child: DropdownButton<int>(
        value: value,
        underline: Container(),
        items: List.generate(24, (i) => DropdownMenuItem(value: i, child: Text("$i:00"))),
        onChanged: onChanged,
      ),
    );
  }

  // --- UI PRINCIPAL ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: user == null
          ? const Center(child: Text("Error de sesión"))
          : StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(user!.uid).snapshots(),
              builder: (context, userSnap) {
                if (!userSnap.hasData) return const Center(child: CircularProgressIndicator());
                
                final userData = userSnap.data!.data() as Map<String, dynamic>;
                final name = userData['name'] ?? 'Tutor';
                final rating = (userData['rating'] ?? 5.0).toDouble();
                final reviews = (userData['reviewCount'] ?? 0).toInt();
                final studyPlan = userData['studyPlan'] ?? '';

                return Column(
                  children: [
                    // --- HEADER CON GRADIENTE ---
                    Container(
                      padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 30),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF4F46E5), Color(0xFF818CF8)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
                        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Hola, $name 👋", style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                                  Row(
                                    children: [
                                      const Icon(Icons.star, color: Colors.amber, size: 18),
                                      const SizedBox(width: 4),
                                      Text("$rating ($reviews reseñas)", style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                                    ],
                                  )
                                ],
                              ),
                              CircleAvatar(
                                backgroundColor: Colors.white24,
                                child: IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: () => AuthService().signOut()),
                              )
                            ],
                          ),
                          const SizedBox(height: 25),
                          
                          // BOTONES DE ACCIÓN RÁPIDA
                          Row(
                            children: [
                              _HeaderActionButton(
                                icon: Icons.calendar_month, 
                                label: "Horario", 
                                onTap: () => _showAvailabilityDialog(context)
                              ),
                              const SizedBox(width: 12),
                              _HeaderActionButton(
                                icon: Icons.school, 
                                label: "Plan Estudios", 
                                onTap: () => _showStudyPlanDialog(context, studyPlan)
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // --- LISTA DE CLASES ---
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 10),
                            const Text("Próximas Clases", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                            const SizedBox(height: 10),
                            Expanded(
                              child: StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('bookings')
                                    .where('tutorId', isEqualTo: user!.uid)
                                    .orderBy('date', descending: false)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                                  
                                  final bookings = snapshot.data!.docs;
                                  if (bookings.isEmpty) {
                                    return Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.event_busy, size: 60, color: Colors.grey.shade300),
                                          const SizedBox(height: 10),
                                          Text("No tienes reservas activas.", style: TextStyle(color: Colors.grey.shade500)),
                                        ],
                                      ),
                                    );
                                  }

                                  return ListView.builder(
                                    padding: EdgeInsets.zero,
                                    itemCount: bookings.length,
                                    itemBuilder: (context, index) {
                                      return _buildBookingCard(bookings[index], context);
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildBookingCard(DocumentSnapshot doc, BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final materialUrl = data['materialUrl'];
    final homeworkUrl = data['homeworkUrl'];
    final homeworkStatus = data['homeworkStatus'];
    
    final bool hasMaterial = materialUrl != null && materialUrl.toString().isNotEmpty;
    final bool hasHomework = homeworkUrl != null && homeworkUrl.toString().isNotEmpty;
    final bool isHomeworkSubmitted = homeworkStatus == 'submitted';

    final Timestamp? ts = data['date'] as Timestamp?;
    final date = ts?.toDate() ?? DateTime.now();
    final formattedDate = DateFormat('EEE d MMM').format(date);
    final formattedTime = DateFormat('HH:mm').format(date);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          // NOTIFICACIÓN VERDE DE TAREA ENTREGADA
          if (isHomeworkSubmitted)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: const BoxDecoration(
                color: Color(0xFFECFDF5), // Verde muy claro
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle, size: 16, color: Colors.green),
                  SizedBox(width: 6),
                  Text("¡Tarea entregada por el alumno!", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FECHA LATERAL
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: Colors.indigo.shade50, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      Text(formattedDate, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, fontSize: 12)),
                      Text(formattedTime, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                
                // DETALLES
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['subject'] ?? 'Clase', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.person, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(data['studentName'] ?? 'Estudiante', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      // BOTONES DE ACCIÓN
                      Row(
                        children: [
                          _ActionChip(
                            icon: Icons.upload_file, 
                            label: "Material", 
                            isActive: hasMaterial, 
                            onTap: () => _showLinkDialog(doc.id, materialUrl, 'materialUrl', context)
                          ),
                          const SizedBox(width: 8),
                          _ActionChip(
                            icon: Icons.assignment, 
                            label: "Tarea", 
                            isActive: hasHomework, 
                            onTap: () => _showLinkDialog(doc.id, homeworkUrl, 'homeworkUrl', context)
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- WIDGETS AUXILIARES ---

class _HeaderActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HeaderActionButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white30),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 24),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _ActionChip({required this.icon, required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? Colors.indigo : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: isActive ? null : Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(isActive ? Icons.check : icon, size: 14, color: isActive ? Colors.white : Colors.grey.shade600),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isActive ? Colors.white : Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }
}