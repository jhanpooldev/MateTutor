import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import 'booking_screen.dart';
import 'wallet_screen.dart';
import 'student_materials.dart';
import 'student_progress.dart';

class HomeStudent extends StatefulWidget {
  const HomeStudent({super.key});

  @override
  State<HomeStudent> createState() => _HomeStudentState();
}

class _HomeStudentState extends State<HomeStudent> {
  int _currentIndex = 0;
  
  final List<Widget> _screens = [
    const _SearchTutorTab(),
    const StudentMaterials(),
    const StudentProgress(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: _screens[_currentIndex],
      
      // Botón Flotante (Billetera) con estilo mejorado
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen())),
        backgroundColor: Colors.amber[400],
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.account_balance_wallet, color: Colors.black87, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      // Navegación Inferior Moderna
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          selectedItemColor: const Color(0xFF4F46E5),
          unselectedItemColor: Colors.grey[400],
          backgroundColor: Colors.white,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.search_rounded), label: "Explorar"),
            BottomNavigationBarItem(icon: Icon(Icons.source_rounded), label: "Materiales"),
            BottomNavigationBarItem(icon: Icon(Icons.insert_chart_rounded), label: "Progreso"),
          ],
        ),
      ),
    );
  }
}

// --- PESTAÑA DE BÚSQUEDA Y FILTROS ---
class _SearchTutorTab extends StatefulWidget {
  const _SearchTutorTab();
  @override
  State<_SearchTutorTab> createState() => _SearchTutorTabState();
}

class _SearchTutorTabState extends State<_SearchTutorTab> {
  final user = FirebaseAuth.instance.currentUser;
  
  // Estados de Filtros
  String _selectedLevel = 'Todos';
  String _searchQuery = '';
  int? _selectedHourFilter;
  int? _selectedDayFilter; // Nuevo Filtro: 1=Lun, 7=Dom

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // --- HEADER CON GRADIENTE ---
        Container(
          padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 24),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4F46E5), Color(0xFF818CF8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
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
                      Text("Hola, ${user?.displayName?.split(' ')[0] ?? 'Estudiante'} 👋", 
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)
                      ),
                      const SizedBox(height: 4),
                      const Text("Encuentra a tu tutor ideal", 
                        style: TextStyle(color: Colors.white70, fontSize: 14)
                      ),
                    ],
                  ),
                  CircleAvatar(
                    backgroundColor: Colors.white24,
                    child: IconButton(
                      icon: const Icon(Icons.logout, color: Colors.white),
                      onPressed: () => AuthService().signOut(),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 24),
              
              // BARRA DE BÚSQUEDA FLOTANTE
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
                ),
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: "Buscar por materia o nombre...",
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF4F46E5)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  ),
                ),
              ),
            ],
          ),
        ),

        // --- FILTROS HORIZONTALES ---
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              // 1. Filtro Nivel
              _buildFilterLabel("Nivel:"),
              _FilterChip(label: 'Todos', isSelected: _selectedLevel == 'Todos', onTap: () => setState(() => _selectedLevel = 'Todos')),
              _FilterChip(label: 'Escolar', isSelected: _selectedLevel == 'Escolar', onTap: () => setState(() => _selectedLevel = 'Escolar')),
              _FilterChip(label: 'Univ.', isSelected: _selectedLevel == 'Universitario', onTap: () => setState(() => _selectedLevel = 'Universitario')),
              
              const SizedBox(width: 16),
              Container(width: 1, height: 24, color: Colors.grey[300]), // Separador
              const SizedBox(width: 16),

              // 2. Filtro Día (NUEVO)
              _buildFilterLabel("Día:"),
              _buildDropdownFilter<int>(
                value: _selectedDayFilter,
                hint: "Cualquiera",
                icon: Icons.calendar_today,
                items: List.generate(7, (index) {
                  final days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
                  return DropdownMenuItem(value: index + 1, child: Text(days[index]));
                }),
                onChanged: (val) => setState(() => _selectedDayFilter = val),
              ),

              const SizedBox(width: 10),

              // 3. Filtro Hora
              _buildFilterLabel("Hora:"),
              _buildDropdownFilter<int>(
                value: _selectedHourFilter,
                hint: "Cualquiera",
                icon: Icons.access_time,
                items: List.generate(14, (index) {
                  int hour = index + 7; 
                  return DropdownMenuItem(value: hour, child: Text("$hour:00"));
                }),
                onChanged: (val) => setState(() => _selectedHourFilter = val),
              ),
            ],
          ),
        ),

        // --- LISTA DE RESULTADOS ---
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'tutor').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              
              final docs = snapshot.data!.docs;
              
              // --- LÓGICA DE FILTRADO ---
              final tutors = docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                
                final name = (data['name'] ?? '').toString().toLowerCase();
                final subjects = (data['subjects'] ?? []).toString().toLowerCase();
                final level = (data['level'] ?? 'Escolar');
                
                final int availStart = (data['availStart'] as num?)?.toInt() ?? 8;
                final int availEnd = (data['availEnd'] as num?)?.toInt() ?? 17;
                final List<dynamic> availDays = data['availDays'] ?? [1,2,3,4,5]; // Días que trabaja el tutor

                // Filtros
                bool matchText = name.contains(_searchQuery.toLowerCase()) || subjects.contains(_searchQuery.toLowerCase());
                bool matchLevel = _selectedLevel == 'Todos' || level == _selectedLevel;
                
                // Filtro Hora: La hora seleccionada debe estar dentro del rango del tutor
                bool matchTime = _selectedHourFilter == null || (_selectedHourFilter! >= availStart && _selectedHourFilter! < availEnd);
                
                // Filtro Día (NUEVO): El día seleccionado debe estar en la lista de días del tutor
                bool matchDay = _selectedDayFilter == null || availDays.contains(_selectedDayFilter);

                return matchText && matchLevel && matchTime && matchDay;
              }).toList();

              if (tutors.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off_rounded, size: 60, color: Colors.grey[300]),
                      const SizedBox(height: 10),
                      Text("No encontramos tutores para esa combinación.", style: TextStyle(color: Colors.grey[500])),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                itemCount: tutors.length,
                itemBuilder: (context, index) {
                  return _buildTutorCard(tutors[index], context);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // --- WIDGETS DE UI ---

  Widget _buildFilterLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(text, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700], fontSize: 12)),
    );
  }

  Widget _buildDropdownFilter<T>({required T? value, required String hint, required IconData icon, required List<DropdownMenuItem<T>> items, required ValueChanged<T?> onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
      decoration: BoxDecoration(
        color: value != null ? const Color(0xFF4F46E5).withOpacity(0.1) : Colors.white,
        border: Border.all(color: value != null ? const Color(0xFF4F46E5) : Colors.grey.shade300),
        borderRadius: BorderRadius.circular(20),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Row(children: [Icon(icon, size: 14, color: Colors.grey), const SizedBox(width: 4), Text(hint, style: const TextStyle(fontSize: 12))]),
          icon: const Icon(Icons.arrow_drop_down, size: 18),
          items: [
            DropdownMenuItem<T>(value: null, child: const Text("Todos", style: TextStyle(fontWeight: FontWeight.bold))),
            ...items
          ],
          onChanged: onChanged,
          style: const TextStyle(color: Colors.black87, fontSize: 13),
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildTutorCard(DocumentSnapshot doc, BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    data['uid'] = doc.id;
    
    final name = data['name'] ?? 'Tutor';
    final subjects = List<String>.from(data['subjects'] ?? []);
    final level = data['level'] ?? 'General';
    final rate = (data['hourlyRate'] as num?)?.toDouble() ?? 0.0;
    final rating = (data['rating'] as num?)?.toDouble() ?? 5.0;
    
    // Info Horario para mostrar
    final start = data['availStart'] ?? 8;
    final end = data['availEnd'] ?? 17;
    // Contamos días para mostrar resumen (ej: "L-V" o "5 días/sem")
    final daysCount = (data['availDays'] as List?)?.length ?? 5;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar con Rating
                Column(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.indigo.shade50,
                      child: Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.indigo)),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        children: [
                          const Icon(Icons.star, size: 10, color: Colors.amber),
                          const SizedBox(width: 2),
                          Text(rating.toStringAsFixed(1), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black87)),
                        ],
                      ),
                    )
                  ],
                ),
                const SizedBox(width: 16),
                
                // Info Central
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: subjects.take(3).map((s) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(4)),
                          child: Text(s, style: TextStyle(fontSize: 11, color: Colors.grey[700])),
                        )).toList(),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.school_outlined, size: 14, color: Colors.indigo[300]),
                          const SizedBox(width: 4),
                          Text(level, style: TextStyle(fontSize: 12, color: Colors.indigo[400], fontWeight: FontWeight.w500)),
                          const SizedBox(width: 12),
                          Icon(Icons.schedule, size: 14, color: Colors.green[600]),
                          const SizedBox(width: 4),
                          Text("$start:00 - $end:00 ($daysCount días)", style: TextStyle(fontSize: 12, color: Colors.green[700], fontWeight: FontWeight.w500)),
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
            const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Tarifa por hora", style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text("\$$rate", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                  ],
                ),
                ElevatedButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookingScreen(tutorData: data))),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    elevation: 0,
                  ),
                  child: const Text("Reservar"),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4F46E5) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? const Color(0xFF4F46E5) : Colors.grey.shade300),
          boxShadow: isSelected ? [BoxShadow(color: const Color(0xFF4F46E5).withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2))] : [],
        ),
        child: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.grey[700], fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    );
  }
}