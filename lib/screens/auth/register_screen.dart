import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controladores Básicos
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  
  // Controladores Tutor (Mejora solicitada)
  final _priceController = TextEditingController();
  
  // Estado
  String _selectedRole = 'student'; 
  String _selectedLevel = 'Escolar'; // Valor por defecto
  List<String> _selectedSubjects = []; // Lista para múltiples materias
  bool _isLoading = false;
  final AuthService _auth = AuthService();

  // Lista estática de materias disponibles para elegir
  final List<String> _availableSubjects = [
    'Aritmética',
    'Álgebra',
    'Geometría',
    'Trigonometría',
    'Cálculo I',
    'Cálculo II',
    'Estadística',
    'Física',
  ];

  void _register() async {
    if (!_formKey.currentState!.validate()) return;

    // Validación extra para Tutor
    if (_selectedRole == 'tutor') {
      if (_selectedSubjects.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Por favor selecciona al menos una materia."))
        );
        return;
      }
    }

    setState(() => _isLoading = true);
    try {
      await _auth.signUp(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
        name: _nameController.text.trim(),
        role: _selectedRole,
        // Pasamos los datos extra (si es estudiante, se ignoran en el servicio)
        subjects: _selectedSubjects,
        level: _selectedLevel,
        hourlyRate: double.tryParse(_priceController.text) ?? 15.0,
      );
      
      if (mounted) Navigator.pop(context); 
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al registrar: $e")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Crear Cuenta")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text("Únete como...", style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              
              // --- SELECCIÓN DE ROL ---
              Row(
                children: [
                  Expanded(
                    child: _RoleCard(
                      title: "Estudiante",
                      icon: Icons.person,
                      isSelected: _selectedRole == 'student',
                      onTap: () => setState(() => _selectedRole = 'student'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _RoleCard(
                      title: "Tutor",
                      icon: Icons.school,
                      isSelected: _selectedRole == 'tutor',
                      onTap: () => setState(() => _selectedRole = 'tutor'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // --- DATOS BÁSICOS ---
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Nombre Completo", prefixIcon: Icon(Icons.badge_outlined)),
                validator: (v) => v!.isEmpty ? "Campo requerido" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: "Correo Electrónico", prefixIcon: Icon(Icons.email_outlined)),
                validator: (v) => !v!.contains('@') ? "Correo inválido" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passController,
                obscureText: true,
                decoration: const InputDecoration(labelText: "Contraseña", prefixIcon: Icon(Icons.lock_outlined)),
                validator: (v) => v!.length < 6 ? "Mínimo 6 caracteres" : null,
              ),

              // --- SECCIÓN EXTRA SOLO PARA TUTORES ---
              if (_selectedRole == 'tutor') ...[
                const SizedBox(height: 30),
                const Divider(),
                Text("Perfil del Profesor", style: Theme.of(context).textTheme.titleMedium?.copyWith(color: const Color(0xFF4F46E5), fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),

                // 1. Selector de Nivel (Dropdown)
                DropdownButtonFormField<String>(
                  value: _selectedLevel,
                  decoration: const InputDecoration(
                    labelText: "Nivel de Enseñanza",
                    prefixIcon: Icon(Icons.layers_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Escolar', child: Text("Nivel Escolar (Primaria/Secundaria)")),
                    DropdownMenuItem(value: 'Universitario', child: Text("Nivel Universitario")),
                  ],
                  onChanged: (val) => setState(() => _selectedLevel = val!),
                ),
                const SizedBox(height: 16),

                // 2. Tarifa por Hora (Mejora Extra)
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "Tarifa por Hora (\$)",
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                  validator: (v) {
                    if (_selectedRole == 'tutor' && (v == null || v.isEmpty)) return "Ingresa tu tarifa";
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // 3. Selector de Materias (Chips Multi-selección)
                const Text("Materias que dictas (Selecciona varias):", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: _availableSubjects.map((subject) {
                    final isSelected = _selectedSubjects.contains(subject);
                    return FilterChip(
                      label: Text(subject),
                      selected: isSelected,
                      selectedColor: const Color(0xFF4F46E5).withOpacity(0.2),
                      checkmarkColor: const Color(0xFF4F46E5),
                      labelStyle: TextStyle(
                        color: isSelected ? const Color(0xFF4F46E5) : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedSubjects.add(subject);
                          } else {
                            _selectedSubjects.remove(subject);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 32),
              
              // --- BOTÓN REGISTRO ---
              ElevatedButton(
                onPressed: _isLoading ? null : _register,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : Text(_selectedRole == 'tutor' ? "REGISTRARSE COMO PROFESOR" : "CREAR CUENTA ESTUDIANTE"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget auxiliar para las tarjetas de rol
class _RoleCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4F46E5).withOpacity(0.1) : Colors.white,
          border: Border.all(
            color: isSelected ? const Color(0xFF4F46E5) : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected ? [BoxShadow(color: const Color(0xFF4F46E5).withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))] : [],
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: isSelected ? const Color(0xFF4F46E5) : Colors.grey),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? const Color(0xFF4F46E5) : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}