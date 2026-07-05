// lib/domain/models/support_ticket.dart
// Modelo de un ticket de soporte/servicio al cliente.

enum SupportTicketCategory { reserva, pago, cuenta, otro }

enum SupportTicketStatus { pending, resolved }

SupportTicketCategory _categoryFromName(String? name) {
  return SupportTicketCategory.values.firstWhere(
    (c) => c.name == name,
    orElse: () => SupportTicketCategory.otro,
  );
}

SupportTicketStatus _statusFromName(String? name) {
  return SupportTicketStatus.values.firstWhere(
    (s) => s.name == name,
    orElse: () => SupportTicketStatus.pending,
  );
}

String categoryLabel(SupportTicketCategory category) {
  switch (category) {
    case SupportTicketCategory.reserva:
      return 'Reserva';
    case SupportTicketCategory.pago:
      return 'Pago';
    case SupportTicketCategory.cuenta:
      return 'Cuenta';
    case SupportTicketCategory.otro:
      return 'Otro';
  }
}

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.userName,
    required this.subject,
    required this.description,
    required this.category,
    this.status = SupportTicketStatus.pending,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String userEmail;
  final String userName;
  final String subject;
  final String description;
  final SupportTicketCategory category;
  final SupportTicketStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SupportTicket copyWith({
    SupportTicketStatus? status,
    DateTime? updatedAt,
  }) {
    return SupportTicket(
      id: id,
      userId: userId,
      userEmail: userEmail,
      userName: userName,
      subject: subject,
      description: description,
      category: category,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userEmail': userEmail,
      'userName': userName,
      'subject': subject,
      'description': description,
      'category': category.name,
      'status': status.name,
    };
  }

  factory SupportTicket.fromMap(
    String id,
    Map<String, dynamic> map, {
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SupportTicket(
      id: id,
      userId: (map['userId'] ?? '').toString(),
      userEmail: (map['userEmail'] ?? '').toString(),
      userName: (map['userName'] ?? '').toString(),
      subject: (map['subject'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      category: _categoryFromName(map['category']?.toString()),
      status: _statusFromName(map['status']?.toString()),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
