// lib/data/services/support_ticket_service.dart
// Servicio de "Servicio al cliente": permite a un usuario enviar una
// consulta/ticket de soporte, y al administrador verla y resolverla.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/app_user.dart';
import '../../domain/models/support_ticket.dart';

class SupportTicketService {
  SupportTicketService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _tickets =>
      _firestore.collection('support_tickets');

  /// Stream de todos los tickets, usado por el panel del administrador.
  Stream<List<SupportTicket>> watchTickets() {
    return _tickets
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_fromDoc).toList());
  }

  /// Stream de los tickets de un usuario especifico, usado en su perfil.
  Stream<List<SupportTicket>> watchUserTickets(String userId) {
    return _tickets
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final tickets = snapshot.docs.map(_fromDoc).toList();
          tickets.sort((a, b) {
            final aDate = a.createdAt ?? DateTime(2000);
            final bDate = b.createdAt ?? DateTime(2000);
            return bDate.compareTo(aDate);
          });
          return tickets;
        });
  }

  Future<void> submit(
    AppUser user, {
    required String subject,
    required String description,
    required SupportTicketCategory category,
  }) async {
    await _tickets.add({
      ...SupportTicket(
        id: '',
        userId: user.id,
        userEmail: user.email,
        userName: user.name,
        subject: subject.trim(),
        description: description.trim(),
        category: category,
      ).toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markResolved(String ticketId) {
    return _tickets.doc(ticketId).set({
      'status': SupportTicketStatus.resolved.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  SupportTicket _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    return SupportTicket.fromMap(
      doc.id,
      data,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
      updatedAt: updatedAt is Timestamp ? updatedAt.toDate() : null,
    );
  }
}
