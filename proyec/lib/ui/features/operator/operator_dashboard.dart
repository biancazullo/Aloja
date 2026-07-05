// lib/ui/features/operator/operator_dashboard.dart
// Panel del Operador: mis publicaciones + historial de reservas (auto-aprobadas).

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/services/reservation_service.dart';
import '../../../domain/models/app_user.dart';
import '../../../domain/models/listing.dart';

class OperatorDashboard extends StatefulWidget {
  const OperatorDashboard({
    super.key,
    required this.user,
    required this.allListings,
    required this.onSaveListing,
    required this.onDeleteListing,
    required this.onToggleStatus,
  });

  final AppUser user;
  final List<AlojaListing> allListings;
  final void Function(AlojaListing) onSaveListing;
  final void Function(AlojaListing) onDeleteListing;
  final void Function(AlojaListing) onToggleStatus;

  @override
  State<OperatorDashboard> createState() => _OperatorDashboardState();
}

class _OperatorDashboardState extends State<OperatorDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _reservationService = ReservationService();
  List<Reservation> _reservations = [];
  StreamSubscription<List<Reservation>>? _resSub;

  List<AlojaListing> get _myListings =>
      widget.allListings.where((l) => l.ownerId == widget.user.id).toList();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _resSub = _reservationService
        .watchByOperator(widget.user.id)
        .listen(
          (list) {
            if (mounted) setState(() => _reservations = list);
          },
          onError: (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No se pudo cargar el historial de reservas.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
        );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _resSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Operador · ${widget.user.firstName}'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.home_work_outlined), text: 'Mis Ofertas'),
            Tab(icon: Icon(Icons.history), text: 'Historial'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _MyListingsTab(
            listings: _myListings,
            onDelete: widget.onDeleteListing,
            onToggleStatus: widget.onToggleStatus,
          ),
          _HistoryTab(reservations: _reservations),
        ],
      ),
    );
  }
}

class _MyListingsTab extends StatelessWidget {
  const _MyListingsTab({
    required this.listings,
    required this.onDelete,
    required this.onToggleStatus,
  });

  final List<AlojaListing> listings;
  final ValueChanged<AlojaListing> onDelete;
  final ValueChanged<AlojaListing> onToggleStatus;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Mis publicaciones',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              Text(
                'Crea nuevas desde el ícono "Nueva publicacion" en el inicio',
                style: TextStyle(color: Colors.black45, fontSize: 12),
              ),
            ],
          ),
        ),
        Expanded(
          child: listings.isEmpty
              ? const Center(child: Text('Aún no tienes ofertas publicadas'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: listings.length,
                  itemBuilder: (context, i) {
                    final l = listings[i];
                    final statusLabel = switch (l.status) {
                      ListingStatus.active => 'Activa',
                      ListingStatus.paused => 'Pausada',
                      ListingStatus.pendingApproval => 'Pendiente aprobación',
                      ListingStatus.rejected => 'Rechazada',
                    };
                    final statusColor = switch (l.status) {
                      ListingStatus.active => Colors.green,
                      ListingStatus.paused => Colors.orange,
                      ListingStatus.pendingApproval => Colors.amber.shade700,
                      ListingStatus.rejected => Colors.red,
                    };
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: l.imageUrl.startsWith('data:image')
                              ? Image.memory(
                                  Uri.parse(l.imageUrl).data!.contentAsBytes(),
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.image_not_supported),
                                )
                              : Image.network(
                                  l.imageUrl,
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.image_not_supported),
                                ),
                        ),
                        title: Text(
                          l.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${l.city} · ${l.priceLabel} · '
                              '${l.maxReservations == 0 ? "Sin límite de reservas" : "${l.currentReservations}/${l.maxReservations} reservas"}',
                            ),
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => onToggleStatus(l),
                              icon: Icon(
                                l.status == ListingStatus.active
                                    ? Icons.pause_circle_outline
                                    : Icons.play_circle_outline,
                              ),
                              tooltip: 'Pausar/Activar',
                            ),
                            IconButton(
                              onPressed: () => onDelete(l),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              tooltip: 'Eliminar',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.reservations});
  final List<Reservation> reservations;

  @override
  Widget build(BuildContext context) {
    if (reservations.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 64, color: Colors.black26),
            SizedBox(height: 16),
            Text(
              'Aún no hay reservas',
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: reservations.length,
      itemBuilder: (context, i) {
        final res = reservations[i];
        final color = switch (res.status) {
          ReservationStatus.accepted => Colors.green,
          ReservationStatus.cancelled => Colors.orange,
          _ => Colors.blue,
        };
        final label = switch (res.status) {
          ReservationStatus.accepted => 'Confirmada',
          ReservationStatus.cancelled => 'Cancelada',
          _ => 'Completada',
        };
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(
                res.status == ReservationStatus.accepted
                    ? Icons.check_circle_outline
                    : Icons.cancel_outlined,
                color: color,
              ),
            ),
            title: Text(
              res.listingTitle,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${res.travelerName} · ${res.nights} noches · \$${res.total}',
            ),
            trailing: Chip(
              label: Text(
                label,
                style: TextStyle(color: color, fontSize: 12),
              ),
              backgroundColor: color.withValues(alpha: 0.1),
              side: BorderSide(color: color.withValues(alpha: 0.3)),
            ),
          ),
        );
      },
    );
  }
}
