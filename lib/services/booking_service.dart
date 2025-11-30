import 'package:cloud_firestore/cloud_firestore.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Crear una nueva reserva
  Future<void> createBooking({
    required String studentId,
    required String studentName,
    required String tutorId,
    required String tutorName,
    required String subject,
    required DateTime date,
    required double price,
  }) async {
    await _firestore.collection('bookings').add({
      'studentId': studentId,
      'studentName': studentName,
      'tutorId': tutorId,
      'tutorName': tutorName,
      'subject': subject,
      'date': Timestamp.fromDate(date),
      'price': price,
      'status': 'pendiente', // pendiente, confirmada, completada
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Obtener reservas de un usuario (sea tutor o estudiante)
  Stream<QuerySnapshot> getBookings(String userId, {bool isTutor = false}) {
    String field = isTutor ? 'tutorId' : 'studentId';
    return _firestore
        .collection('bookings')
        .where(field, isEqualTo: userId)
        .orderBy('date', descending: false) // Ordenar por fecha de la clase
        .snapshots();
  }
}