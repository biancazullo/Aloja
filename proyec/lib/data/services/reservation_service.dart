// lib/data/services/reservation_service.dart
// Servicio para gestionar reservas en Firestore entre viajeros y operadores.

import 'package:cloud_firestore/cloud_firestore.dart';

enum ReservationStatus { pending, accepted, rejected, cancelled, completed }

class Reservation {
  const Reservation({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingCity,
    required this.operatorId,
    required this.travelerId,
    required this.travelerName,
    required this.nights,
    required this.total,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String listingCity;
  final String operatorId;
  final String travelerId;
  final String travelerName;
  final int nights;
  final int total;
  final ReservationStatus status;
  final DateTime? createdAt;

  Reservation copyWith({ReservationStatus? status}) {
    return Reservation(
      id: id,
      listingId: listingId,
      listingTitle: listingTitle,
      listingCity: listingCity,
      operatorId: operatorId,
      travelerId: travelerId,
      travelerName: travelerName,
      nights: nights,
      total: total,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'listingId': listingId,
    'listingTitle': listingTitle,
    'listingCity': listingCity,
    'operatorId': operatorId,
    'travelerId': travelerId,
    'travelerName': travelerName,
    'nights': nights,
    'total': total,
    // Las reservas se aprueban automáticamente al crearse (reserva instantánea).
    'status': ReservationStatus.accepted.name,
    'createdAt': FieldValue.serverTimestamp(),
  };

  factory Reservation.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final createdAt = data['createdAt'];
    return Reservation(
      id: doc.id,
      listingId: (data['listingId'] ?? '').toString(),
      listingTitle: (data['listingTitle'] ?? '').toString(),
      listingCity: (data['listingCity'] ?? '').toString(),
      operatorId: (data['operatorId'] ?? '').toString(),
      travelerId: (data['travelerId'] ?? '').toString(),
      travelerName: (data['travelerName'] ?? '').toString(),
      nights: int.tryParse((data['nights'] ?? '0').toString()) ?? 0,
      total: int.tryParse((data['total'] ?? '0').toString()) ?? 0,
      status: ReservationStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => ReservationStatus.pending,
      ),
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }
}

class ReservationService {
  ReservationService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('reservations');

  Future<void> create(Reservation reservation) async {
    await _col.add(reservation.toMap());
  }

  Future<void> updateStatus(String id, ReservationStatus status) async {
    await _col.doc(id).update({'status': status.name});
  }

  /// Reservas del viajero (ordenadas por fecha)
  Stream<List<Reservation>> watchByTraveler(String travelerId) {
    return _col
        .where('travelerId', isEqualTo: travelerId)
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(Reservation.fromDoc).toList();
          list.sort((a, b) {
            final ad = a.createdAt ?? DateTime(2000);
            final bd = b.createdAt ?? DateTime(2000);
            return bd.compareTo(ad);
          });
          return list;
        });
  }

  /// Solicitudes recibidas por el operador (todas sus publicaciones)
  Stream<List<Reservation>> watchByOperator(String operatorId) {
    return _col
        .where('operatorId', isEqualTo: operatorId)
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(Reservation.fromDoc).toList();
          list.sort((a, b) {
            final ad = a.createdAt ?? DateTime(2000);
            final bd = b.createdAt ?? DateTime(2000);
            return bd.compareTo(ad);
          });
          return list;
        });
  }
}
