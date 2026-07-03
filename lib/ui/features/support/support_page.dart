// lib/ui/features/support/support_page.dart
// Apartado de "Servicio al cliente": FAQ + formulario de tickets de soporte
// + seguimiento del estado de los tickets enviados por el usuario.

import 'package:flutter/material.dart';

import '../../../data/services/support_ticket_service.dart';
import '../../../domain/models/app_user.dart';
import '../../../domain/models/support_ticket.dart';

const Color _kEmerald = Color(0xFF1B4332);

class SupportPage extends StatefulWidget {
  const SupportPage({super.key, required this.user, this.ticketService});

  final AppUser user;
  final SupportTicketService? ticketService;

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  late final SupportTicketService _service;
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  SupportTicketCategory _category = SupportTicketCategory.reserva;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _service = widget.ticketService ?? SupportTicketService();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitTicket() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      await _service.submit(
        widget.user,
        subject: _subjectController.text,
        description: _descriptionController.text,
        category: _category,
      );
      if (!mounted) return;
      _subjectController.clear();
      _descriptionController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tu consulta fue enviada. Te responderemos pronto.'),
          backgroundColor: _kEmerald,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo enviar tu consulta. Intenta de nuevo.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Servicio al cliente'),
        backgroundColor: _kEmerald,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _FaqSection(),
          const SizedBox(height: 28),
          _buildTicketForm(),
          const SizedBox(height: 28),
          _buildMyTickets(),
          const SizedBox(height: 28),
          const _DirectContactCard(),
        ],
      ),
    );
  }

  Widget _buildTicketForm() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enviar una consulta',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Cuéntanos qué problema tienes y un administrador la revisará.',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<SupportTicketCategory>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  border: OutlineInputBorder(),
                ),
                items: SupportTicketCategory.values
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(categoryLabel(c)),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _category = value ?? _category),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _subjectController,
                decoration: const InputDecoration(
                  labelText: 'Asunto',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Ingresa un asunto'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Describe tu consulta'
                    : null,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _sending ? null : _submitTicket,
                  icon: _sending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send),
                  label: Text(_sending ? 'Enviando...' : 'Enviar consulta'),
                  style: FilledButton.styleFrom(backgroundColor: _kEmerald),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMyTickets() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mis consultas',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<SupportTicket>>(
          stream: _service.watchUserTickets(widget.user.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final tickets = snapshot.data ?? const <SupportTicket>[];
            if (tickets.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Aún no has enviado ninguna consulta.',
                  style: TextStyle(color: Colors.black54),
                ),
              );
            }
            return Column(
              children: tickets
                  .map(
                    (t) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(
                          t.status == SupportTicketStatus.resolved
                              ? Icons.check_circle
                              : Icons.hourglass_top,
                          color: t.status == SupportTicketStatus.resolved
                              ? Colors.green
                              : const Color(0xFFD4A853),
                        ),
                        title: Text(t.subject),
                        subtitle: Text(categoryLabel(t.category)),
                        trailing: Chip(
                          label: Text(
                            t.status == SupportTicketStatus.resolved
                                ? 'Resuelto'
                                : 'Pendiente',
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _FaqSection extends StatelessWidget {
  const _FaqSection();

  static const _faqs = [
    (
      '¿Cómo reservo un alojamiento?',
      'Busca el alojamiento que te interese, revisa su disponibilidad y presiona "Reservar". Podrás elegir el método de pago en el siguiente paso.',
    ),
    (
      '¿Puedo cancelar una reserva?',
      'Sí, desde tu panel puedes ver tus reservas activas y solicitar la cancelación. Las políticas de reembolso dependen del operador.',
    ),
    (
      '¿Qué métodos de pago se aceptan?',
      'Aceptamos tarjeta, pago móvil y transferencia bancaria, según lo que el operador tenga habilitado para su publicación.',
    ),
    (
      '¿Cómo me convierto en operador turístico?',
      'Desde "Mi cuenta" puedes presionar "Solicitud de operador". Un administrador revisará tu solicitud y te asignará un PIN si es aprobada.',
    ),
    (
      '¿Qué hago si el alojamiento no era como lo esperaba?',
      'Puedes dejar una reseña describiendo tu experiencia y enviar una consulta desde esta misma pantalla para que un administrador revise el caso.',
    ),
    (
      '¿Cómo cambio mis datos personales?',
      'Desde "Editar perfil de usuario" puedes actualizar tu nombre, teléfono, sexo y foto. Por seguridad, la cédula, el correo y la fecha de nacimiento no se pueden modificar.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Preguntas frecuentes',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: _faqs
                .map(
                  (faq) => ExpansionTile(
                    title: Text(
                      faq.$1,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            faq.$2,
                            style: const TextStyle(color: Colors.black87),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _DirectContactCard extends StatelessWidget {
  const _DirectContactCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFEBEADB),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: const Padding(
        padding: EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Necesitas ayuda urgente?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.phone, color: _kEmerald, size: 18),
                SizedBox(width: 8),
                Text('+58 412 0000000 (WhatsApp)'),
              ],
            ),
            SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.email_outlined, color: _kEmerald, size: 18),
                SizedBox(width: 8),
                Text('soporte@alojago.com'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
