import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final user = FirebaseAuth.instance.currentUser;
  bool _isLoading = false;

  // --- LÓGICA: RECARGAR SALDO (Simulado) ---
  Future<void> _requestScholarshipRefill() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2)); // Simular proceso bancario

    if (user != null) {
      final userRef = FirebaseFirestore.instance.collection('users').doc(user!.uid);
      
      // Transacción para sumar saldo de forma segura
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(userRef);
        final currentBalance = (snapshot.data()?['balance'] ?? 0).toDouble();
        transaction.update(userRef, {'balance': currentBalance + 100.0});
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text("¡Ampliación de Beca aprobada! (+\$100)"), backgroundColor: Colors.green),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  // --- LÓGICA: COMPRAR PAQUETE ---
  Future<void> _buyPackage(String name, int classes, double price) async {
    setState(() => _isLoading = true);
    final userRef = FirebaseFirestore.instance.collection('users').doc(user!.uid);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(userRef);
        final currentBalance = (snapshot.data()?['balance'] ?? 0).toDouble();
        final currentCredits = (snapshot.data()?['classCredits'] ?? 0).toInt();

        if (currentBalance < price) {
          throw Exception("Saldo insuficiente en tu Beca.");
        }

        // Descontar saldo y sumar créditos
        transaction.update(userRef, {
          'balance': currentBalance - price,
          'classCredits': currentCredits + classes,
        });
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("¡Compraste el $name! Tienes $classes clases nuevas."), backgroundColor: Colors.indigo),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll("Exception: ", "")), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mi Beca y Paquetes"),
        backgroundColor: Colors.indigo.shade900,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
          final balance = (data['balance'] ?? 0).toDouble(); // Saldo en dinero
          final credits = (data['classCredits'] ?? 0).toInt(); // Clases prepagadas

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // TARJETA DE SALDO
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Colors.indigo.shade800, Colors.indigo.shade500]),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.indigo.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                  child: Column(
                    children: [
                      const Text("Saldo de Beca Disponible", style: TextStyle(color: Colors.white70)),
                      Text("\$${balance.toStringAsFixed(2)}", style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.class_, color: Colors.yellowAccent, size: 20),
                          const SizedBox(width: 8),
                          Text("$credits Créditos de Clase", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: _isLoading ? null : _requestScholarshipRefill,
                        icon: const Icon(Icons.add_card),
                        label: const Text("Solicitar Ampliación"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.indigo),
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 30),
                const Text("Paquetes de Clases (Ahorra Saldo)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),

                // PAQUETE 1
                _PackageCard(
                  title: "Pack Salvavidas",
                  subtitle: "3 Clases para salvar el parcial",
                  price: 40.0, // Aprox $13.33 por clase
                  classes: 3,
                  color: Colors.orange,
                  onBuy: () => _buyPackage("Pack Salvavidas", 3, 40.0),
                  isLoading: _isLoading,
                ),

                // PAQUETE 2
                _PackageCard(
                  title: "Pack Maestro",
                  subtitle: "10 Clases para dominar la materia",
                  price: 120.0, // $12.00 por clase (Muy barato)
                  classes: 10,
                  color: Colors.purple,
                  isBestValue: true,
                  onBuy: () => _buyPackage("Pack Maestro", 10, 120.0),
                  isLoading: _isLoading,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double price;
  final int classes;
  final Color color;
  final bool isBestValue;
  final VoidCallback onBuy;
  final bool isLoading;

  const _PackageCard({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.classes,
    required this.color,
    this.isBestValue = false,
    required this.onBuy,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                  child: Icon(Icons.inventory_2, color: color, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                      const SizedBox(height: 4),
                      Text("$classes Créditos", style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Text("\$$price", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                    ElevatedButton(
                      onPressed: isLoading ? null : onBuy,
                      style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 16), elevation: 0),
                      child: const Text("Comprar"),
                    )
                  ],
                )
              ],
            ),
          ),
          if (isBestValue)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: const BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.only(topRight: Radius.circular(16), bottomLeft: Radius.circular(16)),
                ),
                child: const Text("MEJOR PRECIO", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            )
        ],
      ),
    );
  }
}