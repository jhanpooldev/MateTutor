import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/admin_service.dart';

class HomeAdmin extends StatefulWidget {
  const HomeAdmin({super.key});

  @override
  State<HomeAdmin> createState() => _HomeAdminState();
}

class _HomeAdminState extends State<HomeAdmin> {
  final AdminService _adminService = AdminService();
  
  final _escolarController = TextEditingController();
  final _univController = TextEditingController();
  bool _isLoadingConfig = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentRates();
  }

  void _loadCurrentRates() async {
    final rates = await _adminService.getBaseRates();
    setState(() {
      _escolarController.text = rates['escolar'].toString();
      _univController.text = rates['universitario'].toString();
    });
  }

  void _saveRates({bool updateTutors = false}) async {
    setState(() => _isLoadingConfig = true);
    try {
      double escolar = double.tryParse(_escolarController.text) ?? 0;
      double univ = double.tryParse(_univController.text) ?? 0;
      await _adminService.updateBaseRates(escolar, univ);
      if (updateTutors) {
        await _adminService.applyRatesToAllTutors(escolar, univ);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("¡Precios aplicados a todos los tutores!")));
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Configuración guardada")));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isLoadingConfig = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Panel Administrador"),
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => AuthService().signOut(),
            tooltip: "Cerrar Sesión",
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.settings, size: 30),
                const SizedBox(width: 10),
                const Text("Gestión de Tarifas (HU-E3)", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            const Text("Configura los precios base del sistema. Puedes actualizar solo la referencia o forzar el cambio en todos los tutores."),
            const Divider(height: 40),
            
            // Formulario
            const Text("Nivel Escolar", style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(
              controller: _escolarController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.backpack),
                suffixText: "USD / hora",
              ),
            ),
            const SizedBox(height: 20),
            const Text("Nivel Universitario", style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(
              controller: _univController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.school),
                suffixText: "USD / hora",
              ),
            ),
            
            const Spacer(),
            
            // Botones de Acción
            if (_isLoadingConfig) 
              const Center(child: CircularProgressIndicator()) 
            else 
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _saveRates(updateTutors: false),
                      icon: const Icon(Icons.save),
                      label: const Text("GUARDAR CONFIGURACIÓN BASE"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[800], 
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15)
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _saveRates(updateTutors: true),
                      icon: const Icon(Icons.update, color: Colors.red),
                      label: const Text("GUARDAR Y APLICAR A TODOS", style: TextStyle(color: Colors.red)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 15)
                      ),
                    ),
                  ),
                ],
              )
          ],
        ),
      ),
    );
  }
}