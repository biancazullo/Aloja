// lib/ui/features/traveler/traveler_dashboard.dart
// Panel del Viajero: explorar, reservar (Firestore), ver mis reservas en tiempo real.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/services/reservation_service.dart';
import '../../../domain/models/app_user.dart';
import '../../../domain/models/listing.dart';

class TravelerDashboard extends StatefulWidget {
  const TravelerDashboard({
    super.key,
    required this.user,
    required this.listings,
    required this.onReserve,
    required this.onReview,
  });

  final AppUser user;
  final List<AlojaListing> listings;
  final Future<bool> Function(AlojaListing listing, int nights) onReserve;
  final void Function(AlojaListing listing) onReview;

  @override
  State<TravelerDashboard> createState() => _TravelerDashboardState();
}

class _TravelerDashboardState extends State<TravelerDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _reservationService = ReservationService();
  List<Reservation> _myReservations = [];
  StreamSubscription<List<Reservation>>? _resSub;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _resSub = _reservationService
        .watchByTraveler(widget.user.id)
        .listen(
          (list) {
            if (mounted) setState(() => _myReservations = list);
          },
          onError: (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No se pudieron cargar tus reservas.'),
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

  Future<void> _cancelReservation(Reservation res) async {
    await _reservationService.updateStatus(res.id, ReservationStatus.cancelled);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Reserva cancelada')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${widget.user.firstName}'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.search), text: 'Explorar'),
            Tab(icon: Icon(Icons.bookmark_outlined), text: 'Mis Reservas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ExploreTab(
            user: widget.user,
            listings: widget.listings,
            reservationService: _reservationService,
            onReserve: widget.onReserve,
            onReview: widget.onReview,
            onReserved: () => _tabController.animateTo(1),
          ),
          _MyReservationsTab(
            reservations: _myReservations,
            onCancel: _cancelReservation,
            onReview: (res) {
              final listing = widget.listings.firstWhere(
                (l) => l.id == res.listingId,
                orElse: () => AlojaListing(
                  id: res.listingId,
                  ownerId: res.operatorId,
                  title: res.listingTitle,
                  city: res.listingCity,
                  region: '',
                  nightlyPrice: res.total ~/ (res.nights == 0 ? 1 : res.nights),
                  maxGuests: 1,
                  imageUrl: '',
                  tag: '',
                  rating: 0,
                  reviews: const [],
                ),
              );
              widget.onReview(listing);
            },
          ),
        ],
      ),
    );
  }
}

// ── Tab Explorar ──────────────────────────────────────────────────────────
class _ExploreTab extends StatefulWidget {
  const _ExploreTab({
    required this.user,
    required this.listings,
    required this.reservationService,
    required this.onReserve,
    required this.onReview,
    required this.onReserved,
  });

  final AppUser user;
  final List<AlojaListing> listings;
  final ReservationService reservationService;
  final Future<bool> Function(AlojaListing, int) onReserve;
  final void Function(AlojaListing) onReview;
  final VoidCallback onReserved;

  @override
  State<_ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<_ExploreTab> {
  final _searchController = TextEditingController();
  final _maxPriceController = TextEditingController();
  final _guestsController = TextEditingController();
  String _typeFilter = 'Todos';

  List<AlojaListing> get _filtered {
    final maxPrice = int.tryParse(_maxPriceController.text);
    final guests = int.tryParse(_guestsController.text);
    return widget.listings.where((l) {
      final matchSearch = l.matchesSearch(
        destination: _searchController.text,
        maxPrice: maxPrice,
        guests: guests,
      );
      final matchType =
          _typeFilter == 'Todos' || l.accommodationType == _typeFilter;
      return matchSearch && matchType;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _maxPriceController.dispose();
    _guestsController.dispose();
    super.dispose();
  }

  Future<void> _doReserve(AlojaListing listing) async {
    final nights = await _showNightsDialog(context);
    if (nights == null || !mounted) return;

    final ok = await widget.onReserve(listing, nights);
    if (!ok || !mounted) return;

    // Crear reserva en Firestore
    final reservation = Reservation(
      id: '',
      listingId: listing.id,
      listingTitle: listing.title,
      listingCity: listing.city,
      operatorId: listing.ownerId,
      travelerId: widget.user.id,
      travelerName: widget.user.name,
      nights: nights,
      total: listing.nightlyPrice * nights,
      status: ReservationStatus.pending,
    );
    try {
      await widget.reservationService.create(reservation);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El pago se procesó, pero no se pudo guardar la reserva. '
            'Contacta a soporte.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (!mounted) return;
    widget.onReserved();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reserva enviada. Espera la confirmación del operador.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  labelText: 'Destino',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _maxPriceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Precio máx.',
                        prefixIcon: Icon(Icons.attach_money),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _guestsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Huéspedes',
                        prefixIcon: Icon(Icons.group_outlined),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['Todos', 'Hotel', 'Posada', 'Cabaña', 'Apartamento']
                      .map(
                        (type) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(type),
                            selected: _typeFilter == type,
                            onSelected: (_) =>
                                setState(() => _typeFilter = type),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No se encontraron resultados'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final l = filtered[index];
                    return _ListingTile(
                      listing: l,
                      onReserve: () => _doReserve(l),
                      onReview: () => widget.onReview(l),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<int?> _showNightsDialog(BuildContext context) async {
    final controller = TextEditingController(text: '2');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cuántas noches?'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Noches',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(controller.text);
              if (n != null && n > 0) Navigator.pop(ctx, n);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}

class _ListingTile extends StatelessWidget {
  const _ListingTile({
    required this.listing,
    required this.onReserve,
    required this.onReview,
  });

  final AlojaListing listing;
  final VoidCallback onReserve;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 60,
            height: 60,
            child: listing.imageUrl.startsWith('data:image')
                ? _dataUriImage(listing.imageUrl)
                : Image.network(
                    listing.imageUrl,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.image_not_supported),
                  ),
          ),
        ),
        title: Text(
          listing.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${listing.city} · ${listing.priceLabel} · ⭐ ${listing.rating.toStringAsFixed(1)}',
        ),
        trailing: Wrap(
          children: [
            IconButton(
              onPressed: onReview,
              icon: const Icon(Icons.rate_review_outlined),
              tooltip: 'Reseña',
            ),
            FilledButton.icon(
              onPressed: listing.hasAvailability ? onReserve : null,
              icon: const Icon(Icons.credit_card, size: 16),
              label: Text(listing.hasAvailability ? 'Reservar' : 'Agotado'),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tab Mis Reservas ──────────────────────────────────────────────────────
class _MyReservationsTab extends StatelessWidget {
  const _MyReservationsTab({
    required this.reservations,
    required this.onCancel,
    required this.onReview,
  });

  final List<Reservation> reservations;
  final void Function(Reservation) onCancel;
  final void Function(Reservation) onReview;

  @override
  Widget build(BuildContext context) {
    if (reservations.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bookmark_border, size: 64, color: Colors.black26),
            SizedBox(height: 16),
            Text(
              'Aún no tienes reservas',
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: reservations.length,
      itemBuilder: (context, index) {
        final res = reservations[index];
        final color = switch (res.status) {
          ReservationStatus.accepted => Colors.green,
          ReservationStatus.rejected => Colors.red,
          ReservationStatus.cancelled => Colors.orange,
          ReservationStatus.completed => Colors.blue,
          ReservationStatus.pending => Colors.amber,
        };
        final label = switch (res.status) {
          ReservationStatus.accepted => 'Aceptada',
          ReservationStatus.rejected => 'Rechazada',
          ReservationStatus.cancelled => 'Cancelada',
          ReservationStatus.completed => 'Completada',
          ReservationStatus.pending => 'Pendiente',
        };
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        res.listingTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('${res.listingCity} · ${res.nights} noches · \$${res.total}'),
                if (res.status == ReservationStatus.pending ||
                    res.status == ReservationStatus.accepted) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (res.status == ReservationStatus.pending)
                        OutlinedButton.icon(
                          onPressed: () => onCancel(res),
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: const Text('Cancelar'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () => onReview(res),
                        icon: const Icon(Icons.star_outline, size: 16),
                        label: const Text('Reseñar'),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

// Decodifica una imagen guardada como data URI base64 (subida desde la
// galeria). Image.network no puede cargar el esquema "data:" en Windows/
// escritorio, asi que hay que decodificarla manualmente con Image.memory.
Widget _dataUriImage(String dataUri) {
  try {
    return Image.memory(
      Uri.parse(dataUri).data!.contentAsBytes(),
      width: 60,
      height: 60,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          const Icon(Icons.image_not_supported),
    );
  } catch (_) {
    return const Icon(Icons.image_not_supported);
  }
}
