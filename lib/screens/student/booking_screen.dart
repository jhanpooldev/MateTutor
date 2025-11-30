import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mate_tutor/screens/student/wallet_screen.dart';
import '../../services/booking_service.dart';

class BookingScreen extends StatefulWidget {
  final Map<String, dynamic> tutorData; 

  const BookingScreen({super.key, required this.tutorData});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  bool _isLoading = false;
  final user = FirebaseAuth.instance.currentUser;

  // --- NUEVA VARIABLE DE ESTADO ---
  String? _selectedSubject; 

  @override
  void initState() {
    super.initState();
    // Pre-seleccionar la primera materia disponible para facilitar la UX
    List<dynamic> subjects = widget.tutorData['subjects'] ?? [];
    if (subjects.isNotEmpty) {
      _selectedSubject = subjects.first.toString();
    }
  }

  void _processPaymentAndBooking() async {
    // Validación: Si no hay materia seleccionada (ej: tutor sin materias), error.
    if (_selectedSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error: Debes seleccionar una materia")));
      return;
    }

    setState(() => _isLoading = true);
    
    if (user == null) return;

    try {
      final userRef = FirebaseFirestore.instance.collection('users').doc(user!.uid);
      final price = (widget.tutorData['hourlyRate'] ?? 0).toDouble();

      // --- TRANSACCIÓN DE PAGO ---
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final userSnap = await transaction.get(userRef);
        final currentBalance = (userSnap.data()?['balance'] ?? 0).toDouble();
        final currentCredits = (userSnap.data()?['classCredits'] ?? 0).toInt();

        if (currentCredits > 0) {
          transaction.update(userRef, {'classCredits': currentCredits - 1});
        } else if (currentBalance >= price) {
          transaction.update(userRef, {'balance': currentBalance - price});
        } else {
          throw Exception("FONDO_INSUFICIENTE");
        }
      });

      // --- CREAR RESERVA CON LA MATERIA ELEGIDA ---
      await BookingService().createBooking(
        studentId: user!.uid,
        studentName: user!.displayName ?? "Estudiante",
        tutorId: widget.tutorData['uid'], 
        tutorName: widget.tutorData['name'] ?? 'Tutor',
        subject: _selectedSubject!, // <--- Aquí usamos la selección del usuario
        date: _selectedDate,
        price: price, 
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("¡Clase pagada y reservada!"), backgroundColor: Colors.green));
        Navigator.pop(context);
      }

    } catch (e) {
      if (e.toString().contains("FONDO_INSUFICIENTE")) {
        _showInsufficentFundsDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showInsufficentFundsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Beca Insuficiente"),
        content: const Text("No tienes saldo ni créditos disponibles."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen()));
            },
            child: const Text("Ir a mi Beca"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.tutorData['hourlyRate'] ?? 0;
    // Obtenemos la lista segura de materias del profesor
    final List<String> availableSubjects = List<String>.from(widget.tutorData['subjects'] ?? []);

    return Scaffold(
      appBar: AppBar(title: Text("Reserva con ${widget.tutorData['name']}")),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- SELECCIÓN DE MATERIA (NUEVO) ---
            const Text("1. ¿Qué quieres estudiar hoy?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.indigo),
                borderRadius: BorderRadius.circular(12),
                color: Colors.indigo.shade50
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedSubject,
                  hint: const Text("Selecciona el curso"),
                  items: availableSubjects.map((subject) {
                    return DropdownMenuItem(
                      value: subject,
                      child: Text(subject, style: const TextStyle(fontWeight: FontWeight.bold)),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedSubject = val),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // --- SELECCIÓN DE FECHA ---
            const Text("2. Elige fecha y hora:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
            const SizedBox(height: 10),
            ListTile(
              title: Text("${_selectedDate.day}/${_selectedDate.month} a las ${_selectedDate.hour}:00"),
              leading: const Icon(Icons.calendar_today, color: Colors.indigo),
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
              onTap: () async {
                final date = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 30)));
                if (date != null) {
                  final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_selectedDate));
                  if (time != null) setState(() => _selectedDate = DateTime(date.year, date.month, date.day, time.hour, time.minute));
                }
              },
            ),

            const Spacer(),
            
            // --- RESUMEN DE PAGO ---
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
                final credits = (data['classCredits'] ?? 0).toInt();
                bool canPayWithCredit = credits > 0;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Materia:", style: TextStyle(color: Colors.grey)),
                          Text(_selectedSubject ?? "Selecciona...", style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Total a pagar:", style: TextStyle(fontSize: 16)),
                          Text(canPayWithCredit ? "1 Crédito" : "\$$price", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: canPayWithCredit ? Colors.orange : Colors.indigo)),
                        ],
                      ),
                    ],
                  ),
                );
              }
            ),
            const SizedBox(height: 20),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _processPaymentAndBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                  : const Text("CONFIRMAR RESERVA"),
              ),
            )
          ],
        ),
      ),
    );
  }
}