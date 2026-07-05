// lib/main.dart
// CAMBIOS vs original:
// 1. _userRole guardado en estado global
// 2. _openAccount devuelve el rol desde toProfileMap()
// 3. Botón "Panel [Rol]" en AppBar cuando está logueado
// 4. Rutas a TravelerDashboard / OperatorDashboard / AdminDashboard

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'data/repositories/auth_repository.dart';
import 'data/services/listing_service.dart';
import 'data/services/paypal_service.dart';
import 'data/services/user_profile_service.dart';
import 'domain/models/app_user.dart';
import 'domain/models/listing.dart';
import 'firebase_options.dart';
import 'perfil.dart';
import 'registrase.dart';
import 'ui/features/admin/admin_dashboard.dart';
import 'ui/features/operator/operator_dashboard.dart';
import 'ui/features/traveler/traveler_dashboard.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AlojaApp());
}

// Por defecto, Flutter solo permite hacer scroll arrastrando con el dedo
// (touch) o con un lápiz (stylus). Con un mouse, arrastrar con el botón
// izquierdo NO hace scroll (solo la ruedita sí funciona) — por eso en Web,
// Windows, macOS y Linux la pantalla "se queda fija" al intentar bajarla
// con el mouse. Esta clase agrega PointerDeviceKind.mouse a los dispositivos
// permitidos para que también se pueda arrastrar con el mouse.
class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.unknown,
  };
}

class AlojaApp extends StatefulWidget {
  const AlojaApp({super.key, this.authRepository});
  final AuthRepository? authRepository;

  @override
  State<AlojaApp> createState() => _AlojaAppState();
}

class _AlojaAppState extends State<AlojaApp> {
  ThemeMode _themeMode = ThemeMode.light;
  late final AuthRepository _authRepository;

  bool get _isDarkMode => _themeMode == ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? FirebaseAuthRepository();
  }

  void _toggleTheme() => setState(
    () => _themeMode = _isDarkMode ? ThemeMode.light : ThemeMode.dark,
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ALOJA',
      debugShowCheckedModeBanner: false,
      scrollBehavior: AppScrollBehavior(),
      themeMode: _themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kEmerald),
        useMaterial3: true,
        scaffoldBackgroundColor: kCream,
        appBarTheme: const AppBarTheme(
          backgroundColor: kCream,
          foregroundColor: kEmerald,
          elevation: 0,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: kEmeraldLight,
          brightness: Brightness.dark,
        ).copyWith(
          // Fondo principal: gris oscuro cálido, no negro puro
          surface: const Color(0xFF1A1F1C),
          // Fondo de cards y contenedores secundarios
          surfaceContainerHighest: const Color(0xFF252B27),
          // Color primario: verde esmeralda suavizado para dark mode
          primary: kEmeraldLight,
          onPrimary: Colors.white,
          // Textos sobre fondo oscuro
          onSurface: const Color(0xFFE8EDE9),
          onSurfaceVariant: const Color(0xFFB0BAB3),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF141917),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A1F1C),
          foregroundColor: Color(0xFFE8EDE9),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: const CardThemeData(
          color: Color(0xFF252B27),
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF2D342F),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF3D4840)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF3D4840)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kEmeraldLight,
            foregroundColor: const Color(0xFF0D1F14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? kEmeraldLight
                : const Color(0xFF6B7A6E),
          ),
          trackColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? kEmeraldLight.withValues(alpha: 0.4)
                : const Color(0xFF3D4840),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFF2D342F),
          selectedColor: kEmeraldLight.withValues(alpha: 0.25),
          labelStyle: const TextStyle(color: Color(0xFFE8EDE9)),
          side: const BorderSide(color: Color(0xFF3D4840)),
        ),
        dividerColor: const Color(0xFF2D342F),
        iconTheme: const IconThemeData(color: Color(0xFFB0BAB3)),
      ),
      home: AlojaHomePage(
        isDarkMode: _isDarkMode,
        onToggleTheme: _toggleTheme,
        authRepository: _authRepository,
      ),
    );
  }
}

const kEmerald = Color(0xFF1B4332);
const kEmeraldMid = Color(0xFF2D6A4F);
const kEmeraldLight = Color(0xFF52B788);
const kSand = Color(0xFFD4A853);
const kCream = Color(0xFFF8F4EC);
const kTerracotta = Color(0xFFBF6B3D);

String _imageProxy(String url) =>
    'https://images.weserv.nl/?url=${Uri.encodeComponent(url)}&w=900&fit=cover';

final List<AlojaListing> _seedListings = [
  AlojaListing(
    id: 'caracas-altamira',
    ownerId: 'host-1',
    title: 'Apartamento ejecutivo en Altamira',
    city: 'Caracas',
    region: 'Distrito Capital',
    nightlyPrice: 45,
    maxGuests: 3,
    imageUrl: _imageProxy(
      'https://www.huelvainformacion.es/2023/06/20/huelva/Explora-capital-Venezuela-Caracas_1804029652_187279712_1200x675.jpg',
    ),
    tag: 'Oferta',
    rating: 4.8,
    status: ListingStatus.active,
    maxReservations: 10,
    accommodationType: 'Apartamento',
    category: 'Estándar',
    reviews: const [
      ListingReview(
        author: 'Mariana',
        rating: 5,
        comment: 'Muy buena ubicacion y check-in rapido.',
      ),
    ],
  ),
  AlojaListing(
    id: 'posada-roques',
    ownerId: 'host-2',
    title: 'Posada frente al mar',
    city: 'Los Roques',
    region: 'Dependencias Federales',
    nightlyPrice: 120,
    maxGuests: 4,
    imageUrl: _imageProxy(
      'https://elsumario.com/wp-content/uploads/2024/02/Los-Roques-venezuela.jpg',
    ),
    tag: 'Popular',
    rating: 5,
    status: ListingStatus.active,
    maxReservations: 5,
    accommodationType: 'Posada',
    category: 'Premium',
    reviews: const [
      ListingReview(
        author: 'Carlos',
        rating: 5,
        comment: 'Vista excelente y anfitriones atentos.',
      ),
    ],
  ),
  AlojaListing(
    id: 'cabana-merida',
    ownerId: 'host-3',
    title: 'Cabana andina familiar',
    city: 'Merida',
    region: 'Estado Merida',
    nightlyPrice: 38,
    maxGuests: 5,
    imageUrl: _imageProxy(
      'https://i.pinimg.com/originals/e2/c7/af/e2c7afc7725c339858c2347965c5e851.jpg',
    ),
    tag: 'Nuevo',
    rating: 4.6,
    status: ListingStatus.active,
    maxReservations: 0,
    accommodationType: 'Cabaña',
    category: 'Estándar',
    reviews: const [
      ListingReview(
        author: 'Valeria',
        rating: 4,
        comment: 'Comoda para viajar en familia.',
      ),
    ],
  ),
  AlojaListing(
    id: 'margarita-playa',
    ownerId: 'host-4',
    title: 'Casa cerca de Playa El Agua',
    city: 'Margarita',
    region: 'Nueva Esparta',
    nightlyPrice: 75,
    maxGuests: 6,
    imageUrl: _imageProxy(
      'https://tse1.mm.bing.net/th/id/OIP.iWG1J91ZFF-Aog4Nj_jOAgHaEf?rs=1&pid=ImgDetMain&o=7&rm=3',
    ),
    tag: 'Descuento',
    rating: 4.9,
    status: ListingStatus.active,
    maxReservations: 8,
    accommodationType: 'Hotel',
    category: 'Lujo',
    reviews: const [
      ListingReview(
        author: 'Diego',
        rating: 5,
        comment: 'Ideal para una escapada de fin de semana.',
      ),
    ],
  ),
  AlojaListing(
    id: 'canaima-lagoon',
    ownerId: 'host-5',
    title: 'Campamento junto a la laguna de Canaima',
    city: 'Canaima',
    region: 'Estado Bolívar',
    nightlyPrice: 95,
    maxGuests: 4,
    imageUrl: _imageProxy(
      'https://commons.wikimedia.org/wiki/Special:FilePath/Salto_del_Angel-Canaima-Venezuela03.JPG',
    ),
    tag: 'Popular',
    rating: 4.9,
    status: ListingStatus.active,
    maxReservations: 6,
    accommodationType: 'Posada',
    category: 'Premium',
    reviews: const [
      ListingReview(
        author: 'Andrea',
        rating: 5,
        comment: 'La vista al Salto Angel desde el campamento es unica.',
      ),
    ],
  ),
  AlojaListing(
    id: 'choroni-beach',
    ownerId: 'host-6',
    title: 'Posada colonial en Choroní',
    city: 'Choroní',
    region: 'Estado Aragua',
    nightlyPrice: 55,
    maxGuests: 4,
    imageUrl: _imageProxy(
      'https://commons.wikimedia.org/wiki/Special:FilePath/Beach_choroni_venezuela.jpg',
    ),
    tag: 'Nuevo',
    rating: 4.7,
    status: ListingStatus.active,
    maxReservations: 6,
    accommodationType: 'Posada',
    category: 'Estándar',
    reviews: const [
      ListingReview(
        author: 'Luis',
        rating: 4,
        comment: 'Cerca de la playa y el pueblo colonial, muy tranquilo.',
      ),
    ],
  ),
];

// ── HOME PAGE ──────────────────────────────────────────────────────────────
class AlojaHomePage extends StatefulWidget {
  const AlojaHomePage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.authRepository,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final AuthRepository authRepository;

  @override
  State<AlojaHomePage> createState() => _AlojaHomePageState();
}

class _AlojaHomePageState extends State<AlojaHomePage> {
  final _destinationController = TextEditingController();
  final _maxPriceController = TextEditingController();
  final _guestsController = TextEditingController();
  final _nameQueryController = TextEditingController();
  bool _onlyAvailable = false;
  final _scrollController = ScrollController();

  late List<AlojaListing> _listings;
  bool _listingsLoading = false;
  List<AppUser> _allUsers = const [];
  ListingService? _listingService;
  UserProfileService? _userProfileService;
  final PayPalService _paypalService = PayPalService();
  StreamSubscription<List<AlojaListing>>? _listingsSub;
  StreamSubscription<List<AppUser>>? _usersSub;
  int _selectedNav = 0;

  // ── Estado de sesión ──
  bool _isLoggedIn = false;
  String _userId = '';
  String _userFullName = '';
  String _userEmail = '';
  String _userCedula = '';
  String _userPhone = '';
  String _userGender = '';
  String _userBirthday = '';
  UserRole _userRole = UserRole.traveler;
  String _profileImage = '';
  String _operatorPin = '';
  bool _hasUnreadOperatorPin = false;
  String _operatorRequestStatus = '';

  String get _userFirstName {
    final name = _userFullName.trim();
    return name.isEmpty ? '' : name.split(' ').first;
  }

  List<AlojaListing> get _filteredListings {
    final maxPrice = int.tryParse(_maxPriceController.text.trim());
    final guests = int.tryParse(_guestsController.text.trim());
    return _listings
        .where(
          (l) => l.matchesSearch(
            destination: _destinationController.text,
            maxPrice: maxPrice,
            guests: guests,
            nameQuery: _nameQueryController.text,
            onlyAvailable: _onlyAvailable,
          ),
        )
        .toList();
  }

  List<AlojaListing> get _myListings =>
      _listings.where((l) => l.ownerId == _userId).toList();

  bool get _canManageListings =>
      _userRole == UserRole.operator || _userRole == UserRole.admin;

  @override
  void initState() {
    super.initState();
    if (widget.authRepository is! FirebaseAuthRepository) {
      // Sin Firebase real (por ejemplo en pruebas con FakeAuthRepository):
      // se muestran los datos de ejemplo directamente, no hay nada que cargar.
      _listings = [..._seedListings];
      return;
    }

    // Con Firebase real: no mostramos los datos de ejemplo como si fueran
    // reales, porque un instante despues Firestore los reemplaza por los
    // datos verdaderos y se ve como si "cargara otra cosa" de golpe.
    _listings = [];
    _listingsLoading = true;

    _listingService = ListingService();
    _userProfileService = FirestoreUserProfileService();
    unawaited(
      _listingService!.ensureSeedListings(_seedListings).catchError((
        Object e,
      ) {
        // Si esto falla (por ejemplo por reglas de seguridad de Firestore
        // que no dejan escribir publicaciones de otro "dueño"), se ve en
        // la consola de depuracion en vez de fallar en silencio.
        debugPrint('No se pudieron sembrar las publicaciones demo: $e');
      }),
    );
    _listingsSub = _listingService!.watchListings().listen((listings) {
      if (!mounted) return;
      setState(() {
        _listings = listings;
        _listingsLoading = false;
      });
    });
    _usersSub = _userProfileService!.watchUsers().listen((users) {
      if (!mounted) return;
      setState(() {
        _allUsers = users;
        if (_isLoggedIn) {
          final matches = users.where((user) => user.id == _userId);
          if (matches.isNotEmpty) _applyUser(matches.first);
        }
      });
    });
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _maxPriceController.dispose();
    _guestsController.dispose();
    _nameQueryController.dispose();
    _scrollController.dispose();
    _listingsSub?.cancel();
    _usersSub?.cancel();
    super.dispose();
  }

  void _applyUser(AppUser user) {
    final wasRejected = _operatorRequestStatus == 'rejected';
    _userId = user.id;
    _userFullName = user.name;
    _userEmail = user.email;
    _userCedula = user.cedula;
    _userPhone = user.phone;
    _userGender = user.gender;
    _userBirthday = user.birthday;
    _userRole = user.role;
    _profileImage = user.profileImage;
    _operatorPin = user.operatorPin;
    _hasUnreadOperatorPin = user.hasUnreadOperatorPin;
    _operatorRequestStatus = user.operatorRequestStatus;
    if (!wasRejected && user.operatorRequestStatus == 'rejected') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showMessage('Tu solicitud ha sido rechazada');
      });
    }
  }

  // ── Login / Registro ───────────────────────────────────────────────────
  Future<void> _openAccount() async {
    if (_isLoggedIn) {
      final result = await Navigator.of(context).push<Map<String, String>>(
        MaterialPageRoute(
          builder: (context) => ProfilePage(
            authRepository: widget.authRepository,
            userData: {
              'id': _userId,
              'name': _userFullName,
              'email': _userEmail,
              'cedula': _userCedula,
              'phone': _userPhone,
              'gender': _userGender,
              'birthday': _userBirthday,
              'role': _userRole.name,
              'profileImage': _profileImage,
              'operatorPin': _operatorPin,
              'hasUnreadOperatorPin': _hasUnreadOperatorPin.toString(),
              'operatorRequestStatus': _operatorRequestStatus,
            },
          ),
        ),
      );
      if (!mounted || result == null) return;
      if (result['action'] == 'logout') {
        setState(() {
          _isLoggedIn = false;
          _userId = '';
          _userFullName = '';
          _userEmail = '';
          _userCedula = '';
          _userPhone = '';
          _userGender = '';
          _userBirthday = '';
          _userRole = UserRole.traveler;
          _profileImage = '';
          _operatorPin = '';
          _hasUnreadOperatorPin = false;
          _operatorRequestStatus = '';
        });
        _showMessage('Sesion cerrada correctamente');
      } else {
        setState(() {
          _userFullName = result['name'] ?? _userFullName;
          _userId = result['id'] ?? _userId;
          _userEmail = result['email'] ?? _userEmail;
          _userCedula = result['cedula'] ?? _userCedula;
          _userPhone = result['phone'] ?? _userPhone;
          _userGender = result['gender'] ?? _userGender;
          _userBirthday = result['birthday'] ?? _userBirthday;
          _profileImage = result['profileImage'] ?? _profileImage;
          _operatorPin = result['operatorPin'] ?? _operatorPin;
          _hasUnreadOperatorPin = result['hasUnreadOperatorPin'] == 'true';
          _operatorRequestStatus =
              result['operatorRequestStatus'] ?? _operatorRequestStatus;
          final roleStr = result['role'] ?? _userRole.name;
          _userRole = UserRole.values.firstWhere(
            (role) => role.name == roleStr,
            orElse: () => _userRole,
          );
        });
      }
      return;
    }

    final result = await Navigator.of(context).push<Map<String, String>>(
      MaterialPageRoute(
        builder: (context) =>
            RegisterPage(authRepository: widget.authRepository),
      ),
    );
    if (!mounted || result == null) return;

    final roleStr = result['role'] ?? 'traveler';
    final role = UserRole.values.firstWhere(
      (r) => r.name == roleStr,
      orElse: () => UserRole.traveler,
    );

    setState(() {
      _isLoggedIn = true;
      _userId = result['id'] ?? '';
      _userFullName = result['name'] ?? '';
      _userEmail = result['email'] ?? '';
      _userCedula = result['cedula'] ?? '';
      _userPhone = result['phone'] ?? '';
      _userGender = result['gender'] ?? '';
      _userBirthday = result['birthday'] ?? '';
      _userRole = role;
      _profileImage = result['profileImage'] ?? '';
      _operatorPin = result['operatorPin'] ?? '';
      _hasUnreadOperatorPin = result['hasUnreadOperatorPin'] == 'true';
      _operatorRequestStatus = result['operatorRequestStatus'] ?? '';
    });
    _showMessage(
      'Bienvenido, ${_userFirstName.isEmpty ? 'usuario' : _userFirstName}',
    );
  }

  // ── Abrir panel según rol ─────────────────────────────────────────────
  void _openRoleDashboard() {
    if (!_isLoggedIn) return;
    final currentUser = AppUser(
      id: _userId,
      name: _userFullName,
      email: _userEmail,
      phone: _userPhone,
      gender: _userGender,
      birthday: _userBirthday,
      cedula: _userCedula,
      role: _userRole,
      profileImage: _profileImage,
      operatorPin: _operatorPin,
      hasUnreadOperatorPin: _hasUnreadOperatorPin,
      operatorRequestStatus: _operatorRequestStatus,
    );

    switch (_userRole) {
      case UserRole.traveler:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => TravelerDashboard(
              user: currentUser,
              listings: _listings,
              onReserve: (listing, nights) async {
                await _openPaymentFlow(listing, nights: nights);
                return true;
              },
              onReview: (listing) => _openReviewDialog(listing),
            ),
          ),
        );
        break;

      case UserRole.operator:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => OperatorDashboard(
              user: currentUser,
              allListings: _listings,
              onSaveListing: (listing) {
                setState(() {
                  final idx = _listings.indexWhere((l) => l.id == listing.id);
                  if (idx == -1) {
                    _listings.insert(0, listing);
                  } else {
                    _listings[idx] = listing;
                  }
                });
              },
              onDeleteListing: (listing) {
                setState(
                  () => _listings.removeWhere((l) => l.id == listing.id),
                );
              },
              onToggleStatus: _toggleListingStatus,
            ),
          ),
        );
        break;

      case UserRole.admin:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => AdminDashboard(
              admin: currentUser,
              allUsers: _allUsers,
              allListings: _listings,
              onUpdateUser: (user) =>
                  unawaited(_userProfileService?.updateUser(user)),
              onSaveListing: (listing) {
                unawaited(_listingService?.saveListing(listing));
                setState(() {
                  final idx = _listings.indexWhere((l) => l.id == listing.id);
                  if (idx == -1) {
                    _listings.insert(0, listing);
                  } else {
                    _listings[idx] = listing;
                  }
                });
              },
              onDeleteListing: (listing) {
                unawaited(_listingService?.deleteListing(listing.id));
                setState(
                  () => _listings.removeWhere((l) => l.id == listing.id),
                );
              },
            ),
          ),
        );
        break;

      default:
        break;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  // Pantalla dedicada de busqueda (con filtros por tipo de alojamiento).
  // Se abre desde la lupa de la barra superior.
  void _openSearchScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _SearchScreen(
          listingService: _listingService,
          initialListings: _listings,
          onReserve: (listing) => _openPaymentFlow(listing),
        ),
      ),
    );
  }

  Future<void> _openListingForm({AlojaListing? listing}) async {
    if (!_isLoggedIn) {
      await _openAccount();
      if (!mounted || !_isLoggedIn) return;
    }
    if (!_canManageListings) {
      _showMessage('Debes solicitar el rol de operador para publicar posadas');
      return;
    }

    final titleController = TextEditingController(text: listing?.title ?? '');
    final cityController = TextEditingController(text: listing?.city ?? '');
    final regionController = TextEditingController(text: listing?.region ?? '');
    final priceController = TextEditingController(
      text: listing?.nightlyPrice.toString() ?? '',
    );
    final guestsController = TextEditingController(
      text: listing?.maxGuests.toString() ?? '',
    );
    final imageController = TextEditingController(
      text: listing?.imageUrl ?? '',
    );
    Uint8List? pickedImageBytes;
    final maxResController = TextEditingController(
      text: listing?.maxReservations.toString() ?? '0',
    );
    // Variables de dropdown FUERA del StatefulBuilder para evitar el error
    // _dependents.isEmpty. El StatefulBuilder solo las lee/escribe via setDialogState.
    String typeValue = () {
      const types = ['Hotel', 'Posada', 'Cabaña', 'Apartamento', 'Resort'];
      final v = listing?.accommodationType ?? '';
      return types.contains(v) ? v : types.first;
    }();
    String catValue = () {
      const cats = ['Estándar', 'Premium', 'Económico', 'Lujo'];
      final v = listing?.category ?? '';
      return cats.contains(v) ? v : cats.first;
    }();

    // NO usamos Form + GlobalKey dentro del diálogo con StatefulBuilder porque
    // genera el error _dependents.isEmpty. Validamos manualmente en el onPressed.
    String? errorMsg;

    if (!mounted) return;
    final saved = await showDialog<AlojaListing>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            // Validación manual (sin Form widget)
            bool validateFields() {
              if (titleController.text.trim().isEmpty) {
                setDialogState(() => errorMsg = 'El título es obligatorio');
                return false;
              }
              if (cityController.text.trim().isEmpty) {
                setDialogState(() => errorMsg = 'La ciudad es obligatoria');
                return false;
              }
              if (int.tryParse(priceController.text.trim()) == null) {
                setDialogState(() => errorMsg = 'Precio inválido');
                return false;
              }
              if (int.tryParse(guestsController.text.trim()) == null) {
                setDialogState(() => errorMsg = 'Huéspedes inválido');
                return false;
              }
              setDialogState(() => errorMsg = null);
              return true;
            }

            return AlertDialog(
              title: Text(
                listing == null ? 'Nueva publicacion' : 'Editar publicacion',
              ),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (errorMsg != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              errorMsg!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        _DialogField(
                          controller: titleController,
                          label: 'Titulo',
                        ),
                        _DialogField(
                          controller: cityController,
                          label: 'Ciudad',
                        ),
                        _DialogField(
                          controller: regionController,
                          label: 'Region',
                        ),
                        _DialogField(
                          controller: priceController,
                          label: 'Precio por noche',
                          keyboardType: TextInputType.number,
                        ),
                        _DialogField(
                          controller: guestsController,
                          label: 'Huespedes maximos',
                          keyboardType: TextInputType.number,
                        ),
                        _DialogField(
                          controller: maxResController,
                          label: 'Cantidad max. de reservas (0 = sin limite)',
                          keyboardType: TextInputType.number,
                        ),
                        // Tipo de alojamiento
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: DropdownButtonFormField<String>(
                            initialValue: typeValue,
                            decoration: const InputDecoration(
                              labelText: 'Tipo de alojamiento',
                              border: OutlineInputBorder(),
                            ),
                            items: ['Hotel', 'Posada', 'Cabaña', 'Apartamento', 'Resort']
                                .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                                .toList(),
                            onChanged: (v) =>
                                setDialogState(() => typeValue = v ?? typeValue),
                          ),
                        ),
                        // Categoría
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: DropdownButtonFormField<String>(
                            initialValue: catValue,
                            decoration: const InputDecoration(
                              labelText: 'Categoría',
                              border: OutlineInputBorder(),
                            ),
                            items: ['Estándar', 'Premium', 'Económico', 'Lujo']
                                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                .toList(),
                            onChanged: (v) =>
                                setDialogState(() => catValue = v ?? catValue),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Imagen del alojamiento',
                            style: Theme.of(dialogContext).textTheme.labelLarge,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (pickedImageBytes != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              pickedImageBytes!,
                              height: 140,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          )
                        else if (imageController.text.trim().isNotEmpty)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox(
                              height: 140,
                              width: double.infinity,
                              child: buildListingImage(
                                imageController.text.trim(),
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await ImagePicker().pickImage(
                                source: ImageSource.gallery,
                                imageQuality: 80,
                              );
                              if (picked == null) return;
                              final bytes = await picked.readAsBytes();
                              setDialogState(() => pickedImageBytes = bytes);
                            },
                            icon: const Icon(Icons.add_photo_alternate_outlined),
                            label: const Text('Elegir imagen de la galeria'),
                          ),
                        ),
                        const SizedBox(height: 4),
                        _DialogField(
                          controller: imageController,
                          label: 'O pega una URL de imagen (opcional)',
                          validator: (_) => null,
                        ),
                      ],
                    ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    if (!validateFields()) return;
                    final resolvedImage = pickedImageBytes != null
                        ? 'data:image/jpeg;base64,${base64Encode(pickedImageBytes!)}'
                        : (imageController.text.trim().isEmpty
                              ? _seedListings.first.imageUrl
                              : imageController.text.trim());
                    final next = AlojaListing(
                      id:
                          listing?.id ??
                          'listing-${DateTime.now().microsecondsSinceEpoch}',
                      ownerId: _userId,
                      title: titleController.text.trim(),
                      city: cityController.text.trim(),
                      region: regionController.text.trim(),
                      nightlyPrice: int.parse(priceController.text.trim()),
                      maxGuests: int.parse(guestsController.text.trim()),
                      imageUrl: resolvedImage,
                      tag: listing?.tag ?? 'Nuevo',
                      rating: listing?.rating ?? 0,
                      reviews: listing?.reviews ?? const [],
                      status: _userRole == UserRole.admin
                          ? listing?.status ?? ListingStatus.active
                          : listing?.status ?? ListingStatus.pendingApproval,
                      maxReservations:
                          int.tryParse(maxResController.text.trim()) ?? 0,
                      currentReservations: listing?.currentReservations ?? 0,
                      accommodationType: typeValue,
                      category: catValue,
                    );
                    // Evita el crash "_dependents.isEmpty is not true": si
                    // algun campo del Form todavia tiene el foco (teclado
                    // abierto) al momento de cerrar el dialogo, Flutter
                    // puede intentar desmontar el Form mientras ese campo
                    // aun depende de el. Quitamos el foco y diferimos el
                    // pop al siguiente frame para que el desenfoque
                    // termine de procesarse antes de cerrar.
                    FocusScope.of(dialogContext).unfocus();
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, next);
                      }
                    });
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    for (final c in [
      titleController,
      cityController,
      regionController,
      priceController,
      guestsController,
      imageController,
      maxResController,
    ]) {
      c.dispose();
    }

    if (saved == null) return;
    unawaited(_listingService?.saveListing(saved));
    setState(() {
      final index = _listings.indexWhere((item) => item.id == saved.id);
      if (index == -1) {
        _listings.insert(0, saved);
      } else {
        _listings[index] = saved;
      }
    });
    _showMessage('Publicacion guardada');
  }

  void _toggleListingStatus(AlojaListing listing) {
    setState(() {
      final index = _listings.indexWhere((item) => item.id == listing.id);
      final nextStatus = listing.status == ListingStatus.active
          ? ListingStatus.paused
          : ListingStatus.active;
      final updated = listing.copyWith(status: nextStatus);
      _listings[index] = updated;
      unawaited(_listingService?.saveListing(updated));
    });
  }

  void _deleteListing(AlojaListing listing) {
    unawaited(_listingService?.deleteListing(listing.id));
    setState(() => _listings.removeWhere((item) => item.id == listing.id));
    _showMessage('Publicacion eliminada');
  }

  Future<void> _openPaymentFlow(AlojaListing listing, {int nights = 2}) async {
    if (!_isLoggedIn) {
      await _openAccount();
      if (!mounted || !_isLoggedIn) return;
    }
    await _openPayment(listing, initialNights: nights);
  }

  Future<void> _openPayment(
    AlojaListing listing, {
    int initialNights = 2,
  }) async {
    if (!_isLoggedIn) {
      await _openAccount();
      if (!mounted || !_isLoggedIn) return;
    }

    if (!listing.hasAvailability) {
      _showMessage('No hay disponibilidad para este alojamiento');
      return;
    }

    final nightsController = TextEditingController(
      text: initialNights.toString(),
    );
    String method = 'Tarjeta';
    bool isProcessing = false;
    final paid = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final nights = int.tryParse(nightsController.text) ?? 1;
            final total = listing.nightlyPrice * nights.clamp(1, 60);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                8,
                24,
                24 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Confirmar reserva',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('${listing.title} - ${listing.priceLabel}'),
                  if (listing.maxReservations > 0)
                    Text(
                      'Disponibilidad: ${listing.availableSlots} lugares restantes',
                      style: const TextStyle(color: Colors.orange),
                    ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nightsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Noches',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 12),
DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(
                      labelText: 'Metodo de pago',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Tarjeta', child: Text('Tarjeta')),
                      DropdownMenuItem(value: 'Pago movil', child: Text('Pago movil')),
                      DropdownMenuItem(value: 'Transferencia', child: Text('Transferencia')),
                      DropdownMenuItem(value: 'PayPal (Sandbox)', child: Text('PayPal (Sandbox)')),
                    ],
                    onChanged: (v) => setSheetState(() => method = v ?? method),
                  ),
                  const SizedBox(height: 16),
                  _PaymentSummary(total: total, method: method),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: method == 'PayPal (Sandbox)'
                          ? FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFFC439),
                              foregroundColor: const Color(0xFF003087),
                            )
                          : null,
                      onPressed: isProcessing
                          ? null
                          : () async {
                              if (method == 'PayPal (Sandbox)') {
                                setSheetState(() => isProcessing = true);
                                final success = await _payWithPaypalSandbox(
                                  amountUsd: total.toDouble(),
                                  description: listing.title,
                                );
                                setSheetState(() => isProcessing = false);
                                if (success && context.mounted) {
                                  Navigator.pop(context, true);
                                }
                              } else {
                                // Flujo inmediato para los demás métodos
                                Navigator.pop(context, true);
                              }
                            },
                      icon: isProcessing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF003087),
                              ),
                            )
                          : Icon(
                              method == 'PayPal (Sandbox)'
                                  ? Icons.payment
                                  : Icons.lock_outline,
                            ),
                      label: Text(
                        method == 'PayPal (Sandbox)'
                            ? 'Pagar con PayPal (\$${total.toString()})'
                            : 'Pagar \$${total.toString()}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),                                                                       
                ],
              ),
            );
          },
        );
      },
    );
    nightsController.dispose();

    if (paid != true) return;

    // Incrementar contador de reservas
    setState(() {
      final idx = _listings.indexWhere((l) => l.id == listing.id);
      if (idx != -1 && _listings[idx].maxReservations > 0) {
        _listings[idx] = _listings[idx].copyWith(
          currentReservations: _listings[idx].currentReservations + 1,
        );
        unawaited(_listingService?.saveListing(_listings[idx]));
      }
    });

    _showMessage('Pago aprobado. Reserva creada.');
    await _openReviewDialog(listing);
  }

  /// Orquesta el checkout de PayPal Sandbox: crea la orden, abre la página
  /// de aprobación de PayPal en el navegador del sistema, y luego captura
  /// (cobra) la orden una vez que el usuario confirma que aprobó el pago.
  ///
  /// Devuelve true solo si PayPal confirma que la orden quedó COMPLETED.
  Future<bool> _payWithPaypalSandbox({
    required double amountUsd,
    required String description,
  }) async {
    if (!PayPalConfig.isConfigured) {
      _showMessage(
        'PayPal no está configurado. Agrega tus credenciales de Sandbox en '
        'paypal_service.dart.',
      );
      return false;
    }

    PayPalOrder order;
    try {
      order = await _paypalService.createOrder(
        amountUsd: amountUsd,
        description: description,
      );
    } on PayPalException catch (error) {
      _showMessage(error.message);
      return false;
    } catch (_) {
      _showMessage('No se pudo iniciar el pago con PayPal.');
      return false;
    }

    final launched = await launchUrl(
      Uri.parse(order.approveUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      if (mounted) {
        _showMessage('No se pudo abrir la ventana de PayPal.');
      }
      return false;
    }
    if (!mounted) return false;

    // PayPal abre el checkout en el navegador del sistema (no en un WebView
    // dentro de la app), así que le pedimos al usuario que confirme cuando
    // termine, y en ese momento capturamos la orden desde nuestro backend
    // lógico (PayPalService) para verificar el estado real con PayPal.
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmar pago con PayPal'),
          content: const Text(
            'Se abrió una ventana de PayPal (Sandbox) para completar el '
            'pago. Cuando termines de aprobarlo, vuelve aquí y pulsa '
            '"Ya pagué" para confirmar la reserva.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ya pagué'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      _showMessage('Pago cancelado.');
      return false;
    }

    try {
      final captured = await _paypalService.captureOrder(order.orderId);
      if (!captured) {
        _showMessage(
          'PayPal no confirmó el pago todavía. Verifica que hayas aprobado '
          'la orden en la ventana de PayPal e inténtalo de nuevo.',
        );
        return false;
      }
    } on PayPalException catch (error) {
      _showMessage(error.message);
      return false;
    } catch (_) {
      _showMessage('No se pudo confirmar el pago con PayPal.');
      return false;
    }

    return true;
  }

  Future<void> _openReviewDialog(AlojaListing listing) async {
    final commentController = TextEditingController();
    int rating = 5;

    final review = await showDialog<ListingReview>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Dejar comentario'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 4,
                    children: List.generate(5, (index) {
                      final value = index + 1;
                      return IconButton(
                        tooltip: '$value estrellas',
                        onPressed: () => setDialogState(() => rating = value),
                        icon: Icon(
                          value <= rating ? Icons.star : Icons.star_border,
                          color: kSand,
                        ),
                      );
                    }),
                  ),
                  TextField(
                    controller: commentController,
                    minLines: 3,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Comentario',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Omitir'),
                ),
                FilledButton(
                  onPressed: () {
                    final comment = commentController.text.trim();
                    if (comment.isEmpty) return;
                    Navigator.pop(
                      context,
                      ListingReview(
                        author: _userFirstName.isEmpty
                            ? 'Usuario'
                            : _userFirstName,
                        rating: rating,
                        comment: comment,
                      ),
                    );
                  },
                  child: const Text('Publicar'),
                ),
              ],
            );
          },
        );
      },
    );
    commentController.dispose();

    if (review == null) return;
    setState(() {
      final index = _listings.indexWhere((item) => item.id == listing.id);
      _listings[index] = _listings[index].addReview(review);
      unawaited(_listingService?.saveListing(_listings[index]));
    });
    _showMessage('Comentario publicado');
  }

  @override
  Widget build(BuildContext context) {
    final filteredListings = _filteredListings;

    return Scaffold(
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          _AlojaAppBar(
            selectedNav: _selectedNav,
            isDarkMode: widget.isDarkMode,
            isLoggedIn: _isLoggedIn,
            userFirstName: _userFirstName,
            userRole: _userRole,
            hasAccountNotification: _hasUnreadOperatorPin,
            onToggleTheme: widget.onToggleTheme,
            onAccountTap: _openAccount,
            onRoleDashboardTap: _openRoleDashboard,
            onNavTap: (index) => setState(() => _selectedNav = index),
            onSearchTap: _openSearchScreen,
            onLogoTap: () => _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
            ),
          ),
          SliverToBoxAdapter(
            child: _HeroSection(
              destinationController: _destinationController,
              maxPriceController: _maxPriceController,
              guestsController: _guestsController,
              nameQueryController: _nameQueryController,
              onlyAvailable: _onlyAvailable,
              onOnlyAvailableChanged: (v) =>
                  setState(() => _onlyAvailable = v),
            ),
          ),
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: 'Alojamientos disponibles',
              subtitle: _listingsLoading
                  ? 'Cargando...'
                  : '${filteredListings.length} resultados filtrados',
              actionLabel: 'Nueva publicacion',
              showAction: _isLoggedIn && _userRole == UserRole.operator,
              onAction: () => _openListingForm(),
            ),
          ),
          if (_listingsLoading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              sliver: SliverGrid.builder(
                itemCount: filteredListings.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 360,
                  mainAxisExtent: 480,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 18,
                ),
                itemBuilder: (context, index) {
                  final listing = filteredListings[index];
                  return _ListingCard(
                    listing: listing,
                    isOwner: listing.ownerId == _userId,
                    onReserve: () => _openPayment(listing),
                    onReview: () => _openReviewDialog(listing),
                    onEdit: () => _openListingForm(listing: listing),
                    onToggleStatus: () => _toggleListingStatus(listing),
                    onDelete: () => _deleteListing(listing),
                  );
                },
              ),
            ),
          if (_userRole == UserRole.operator) ...[
            SliverToBoxAdapter(
              child: _HostPanel(
                isLoggedIn: _isLoggedIn,
                canManageListings: _canManageListings,
                listings: _myListings,
                onCreate: () => _openListingForm(),
                onLogin: _openAccount,
                onEdit: (listing) => _openListingForm(listing: listing),
                onToggleStatus: _toggleListingStatus,
                onDelete: _deleteListing,
              ),
            ),
            SliverToBoxAdapter(
              child: _FeaturesBand(totalListings: _listings.length),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}

// ── APP BAR ────────────────────────────────────────────────────────────────
class _AlojaAppBar extends StatelessWidget {
  const _AlojaAppBar({
    required this.selectedNav,
    required this.isDarkMode,
    required this.isLoggedIn,
    required this.userFirstName,
    required this.userRole,
    required this.hasAccountNotification,
    required this.onToggleTheme,
    required this.onAccountTap,
    required this.onRoleDashboardTap,
    required this.onNavTap,
    required this.onSearchTap,
    required this.onLogoTap,
  });

  final int selectedNav;
  final bool isDarkMode;
  final bool isLoggedIn;
  final String userFirstName;
  final UserRole userRole;
  final bool hasAccountNotification;
  final VoidCallback onToggleTheme;
  final VoidCallback onAccountTap;
  final VoidCallback onRoleDashboardTap;
  final ValueChanged<int> onNavTap;
  final VoidCallback onSearchTap;
  final VoidCallback onLogoTap;

  String get _roleLabel {
    switch (userRole) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.operator:
        return 'Operador';
      default:
        return 'Viajero';
    }
  }

  IconData get _roleIcon {
    switch (userRole) {
      case UserRole.admin:
        return Icons.admin_panel_settings;
      case UserRole.operator:
        return Icons.business;
      default:
        return Icons.backpack;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      toolbarHeight: 72,
      titleSpacing: 20,
      title: Row(
        children: [
          IconButton(
            onPressed: onSearchTap,
            icon: const Icon(Icons.search, color: kEmerald),
            tooltip: 'Buscar alojamientos',
          ),
          GestureDetector(
            onTap: onLogoTap,
            child: Image.network(
              'https://i.postimg.cc/Zn66zqnm/Logo-aloja-en-png-sin-fondo.png',
              height: 40,
              errorBuilder: (context, error, stackTrace) => const Text(
                'ALOJA',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                  color: kEmerald,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          onPressed: onToggleTheme,
          icon: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode),
          tooltip: isDarkMode ? 'Modo claro' : 'Modo oscuro',
        ),
        if (isLoggedIn) ...[
          // Botón de panel según rol
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: OutlinedButton.icon(
              onPressed: onRoleDashboardTap,
              icon: Icon(_roleIcon, size: 16),
              label: Text('Panel $_roleLabel'),
              style: OutlinedButton.styleFrom(
                foregroundColor: kEmerald,
                side: const BorderSide(color: kEmerald),
              ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              FilledButton.icon(
                onPressed: onAccountTap,
                icon: Icon(isLoggedIn ? Icons.verified_user : Icons.person),
                label: Text(isLoggedIn ? 'Hola, $userFirstName' : 'Mi cuenta'),
              ),
              if (hasAccountNotification)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── HERO SECTION con imagen del Salto Ángel ──────────────────────────────
class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.destinationController,
    required this.maxPriceController,
    required this.guestsController,
    required this.nameQueryController,
    required this.onlyAvailable,
    required this.onOnlyAvailableChanged,
  });

  final TextEditingController destinationController;
  final TextEditingController maxPriceController;
  final TextEditingController guestsController;
  final TextEditingController nameQueryController;
  final bool onlyAvailable;
  final ValueChanged<bool> onOnlyAvailableChanged;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(28),
        bottomRight: Radius.circular(28),
      ),
      child: SizedBox(
        height: 380,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Imagen del Salto Angel, Venezuela
            Image.network(
              _imageProxy(
                'https://commons.wikimedia.org/wiki/Special:FilePath/Angel_Falls_in_Venezuela.jpg',
              ),
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (context, error, stackTrace) => Container(color: kEmerald),
            ),
            // Gradiente oscuro a la izquierda para legibilidad
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.75),
                    Colors.black.withValues(alpha: 0.35),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.52, 1.0],
                ),
              ),
            ),
            // Texto izquierda
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 40, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reservas y alojamientos\nen Venezuela',
                        style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                          shadows: [
                            const Shadow(blurRadius: 10, color: Colors.black54, offset: Offset(0, 2)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Busca por destino, compara precios, paga tu reserva y deja feedback después de tu estadía.',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                          height: 1.5,
                          shadows: [const Shadow(blurRadius: 6, color: Colors.black45)],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.showAction,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final bool showAction;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(subtitle),
              ],
            ),
          ),
          if (showAction)
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add_home_work_outlined),
              label: Text(actionLabel),
            ),
        ],
      ),
    );
  }
}

// Renderiza la imagen de un alojamiento, ya sea una URL de red normal o una
// imagen subida desde la galeria (guardada como data URI en base64).
Widget buildListingImage(String imageUrl) {
  final errorPlaceholder = Container(
    color: kEmeraldMid,
    alignment: Alignment.center,
    child: const Icon(Icons.image_not_supported, color: Colors.white),
  );
  if (imageUrl.startsWith('data:image')) {
    try {
      final base64Data = imageUrl.split(',').last;
      return Image.memory(
        base64Decode(base64Data),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => errorPlaceholder,
      );
    } catch (_) {
      return errorPlaceholder;
    }
  }
  return Image.network(
    imageUrl,
    fit: BoxFit.cover,
    errorBuilder: (context, error, stackTrace) => errorPlaceholder,
  );
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({
    required this.listing,
    required this.isOwner,
    required this.onReserve,
    required this.onReview,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  final AlojaListing listing;
  final bool isOwner;
  final VoidCallback onReserve;
  final VoidCallback onReview;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: buildListingImage(listing.imageUrl),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: Chip(
                  label: Text(listing.tag),
                  backgroundColor: Colors.white,
                  side: BorderSide.none,
                ),
              ),
              if (listing.maxReservations > 0 && !listing.hasAvailability)
                Positioned(
                  right: 12,
                  top: 12,
                  child: Chip(
                    label: const Text('Agotado'),
                    backgroundColor: Colors.red,
                    labelStyle: const TextStyle(color: Colors.white),
                    side: BorderSide.none,
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text('${listing.city}, ${listing.region}'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _InlineMetric(
                      icon: Icons.star,
                      value: listing.rating.toStringAsFixed(1),
                      iconColor: kSand,
                    ),
                    _InlineMetric(
                      icon: Icons.group_outlined,
                      value: listing.maxGuests.toString(),
                    ),
                    Text(
                      listing.priceLabel,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    if (listing.maxReservations > 0)
                      _InlineMetric(
                        icon: Icons.confirmation_num_outlined,
                        value: '${listing.availableSlots} disp.',
                        iconColor: listing.hasAvailability
                            ? Colors.green
                            : Colors.red,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 44,
                  child: listing.reviews.isEmpty
                      ? const Text('Sin comentarios todavia')
                      : Text(
                          '"${listing.reviews.last.comment}"',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: listing.hasAvailability ? onReserve : null,
                        icon: const Icon(Icons.credit_card),
                        label: Text(
                          listing.hasAvailability ? 'Reservar' : 'Agotado',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onReview,
                      icon: const Icon(Icons.rate_review_outlined),
                      tooltip: 'Comentar',
                    ),
                    if (isOwner)
                      PopupMenuButton<String>(
                        tooltip: 'Gestionar publicacion',
                        onSelected: (value) {
                          switch (value) {
                            case 'edit':
                              onEdit();
                              break;
                            case 'status':
                              onToggleStatus();
                              break;
                            case 'delete':
                              onDelete();
                              break;
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Editar'),
                          ),
                          PopupMenuItem(
                            value: 'status',
                            child: Text(
                              listing.status == ListingStatus.active
                                  ? 'Pausar'
                                  : 'Activar',
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Eliminar'),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({
    required this.icon,
    required this.value,
    this.iconColor,
  });
  final IconData icon;
  final String value;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 3),
        Text(value),
      ],
    );
  }
}

class _HostPanel extends StatelessWidget {
  const _HostPanel({
    required this.isLoggedIn,
    required this.canManageListings,
    required this.listings,
    required this.onCreate,
    required this.onLogin,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  final bool isLoggedIn;
  final bool canManageListings;
  final List<AlojaListing> listings;
  final VoidCallback onCreate;
  final VoidCallback onLogin;
  final ValueChanged<AlojaListing> onEdit;
  final ValueChanged<AlojaListing> onToggleStatus;
  final ValueChanged<AlojaListing> onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 22, 24, 0),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Gestiona tus publicaciones',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              FilledButton.icon(
                onPressed: isLoggedIn && !canManageListings
                    ? null
                    : isLoggedIn
                    ? onCreate
                    : onLogin,
                icon: Icon(
                  isLoggedIn && canManageListings ? Icons.add : Icons.login,
                ),
                label: Text(
                  isLoggedIn && canManageListings
                      ? 'Crear publicacion'
                      : 'Iniciar registro',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!isLoggedIn)
            const Text('Registrate para administrar alojamientos propios.')
          else if (!canManageListings)
            const Text(
              'Solicita el rol de operador desde Mi cuenta para publicar posadas.',
            )
          else if (listings.isEmpty)
            const Text('Aun no tienes publicaciones creadas.')
          else
            ...listings.map(
              (listing) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  listing.status == ListingStatus.active
                      ? Icons.visibility
                      : Icons.visibility_off,
                ),
                title: Text(listing.title),
                subtitle: Text(
                  '${listing.status == ListingStatus.active ? 'Activa' : 'Pausada'} - ${listing.priceLabel}',
                ),
                trailing: Wrap(
                  children: [
                    IconButton(
                      onPressed: () => onEdit(listing),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      onPressed: () => onToggleStatus(listing),
                      icon: const Icon(Icons.pause_circle_outline),
                    ),
                    IconButton(
                      onPressed: () => onDelete(listing),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FeaturesBand extends StatelessWidget {
  const _FeaturesBand({required this.totalListings});
  final int totalListings;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kEmerald,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Wrap(
        spacing: 28,
        runSpacing: 18,
        children: [
          _Metric(value: '$totalListings', label: 'publicaciones'),
          const _Metric(value: '3', label: 'roles de usuario'),
          const _Metric(value: '100%', label: 'pago simulado'),
          const _Metric(value: '5★', label: 'feedback y calificacion'),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

class _PaymentSummary extends StatelessWidget {
  const _PaymentSummary({required this.total, required this.method});
  final int total;
  final String method;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_outlined),
          const SizedBox(width: 10),
          Expanded(child: Text('Metodo: $method')),
          Text(
            'Total: \$$total',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _DialogField extends StatelessWidget {
  const _DialogField({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator:
            validator ??
            (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Campo requerido';
              }
              if (keyboardType == TextInputType.number &&
                  int.tryParse(value.trim()) == null) {
                return 'Ingresa un numero valido';
              }
              return null;
            },
      ),
    );
  }
}

// ── PANTALLA DE BUSQUEDA DEDICADA ──────────────────────────────────────────
// Se abre desde la lupa de la barra superior del Home. Tiene su propio
// listado en tiempo real (independiente del snapshot que tenia el Home al
// momento de navegar) para evitar que se quede desactualizada.
class _SearchScreen extends StatefulWidget {
  const _SearchScreen({
    required this.listingService,
    required this.initialListings,
    required this.onReserve,
  });

  final ListingService? listingService;
  final List<AlojaListing> initialListings;
  final Future<void> Function(AlojaListing listing) onReserve;

  @override
  State<_SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<_SearchScreen> {
  final _destinationController = TextEditingController();
  final _maxPriceController = TextEditingController();
  final _guestsController = TextEditingController();
  String _typeFilter = 'Todos';

  late List<AlojaListing> _listings = widget.initialListings;
  StreamSubscription<List<AlojaListing>>? _sub;

  @override
  void initState() {
    super.initState();
    final service = widget.listingService;
    if (service != null) {
      _sub = service.watchListings().listen((listings) {
        // Igual que en el Home: si Firestore emite una lista vacia de
        // forma transitoria (por ejemplo justo al iniciar, mientras las
        // escrituras de las publicaciones semilla aun no se confirman en
        // el servidor), no se pisa la lista buena que ya se tenia.
        if (!mounted || listings.isEmpty) return;
        setState(() => _listings = listings);
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _destinationController.dispose();
    _maxPriceController.dispose();
    _guestsController.dispose();
    super.dispose();
  }

  List<AlojaListing> get _filtered {
    final maxPrice = int.tryParse(_maxPriceController.text.trim());
    final guests = int.tryParse(_guestsController.text.trim());
    return _listings.where((l) {
      final matchesSearch = l.matchesSearch(
        destination: _destinationController.text,
        maxPrice: maxPrice,
        guests: guests,
      );
      final matchesType =
          _typeFilter == 'Todos' || l.accommodationType == _typeFilter;
      return matchesSearch && matchesType;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar alojamientos')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _destinationController,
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
                    children:
                        ['Todos', 'Hotel', 'Posada', 'Cabaña', 'Apartamento']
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
                      final listing = filtered[index];
                      return _SearchResultTile(
                        listing: listing,
                        onReserve: () => widget.onReserve(listing),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({required this.listing, required this.onReserve});

  final AlojaListing listing;
  final VoidCallback onReserve;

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
            child: buildListingImage(listing.imageUrl),
          ),
        ),
        title: Text(
          listing.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${listing.city} · ${listing.priceLabel} · ⭐ ${listing.rating.toStringAsFixed(1)}',
        ),
        trailing: FilledButton.icon(
          onPressed: listing.hasAvailability ? onReserve : null,
          icon: const Icon(Icons.credit_card, size: 16),
          label: Text(listing.hasAvailability ? 'Reservar' : 'Agotado'),
          style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
        ),
      ),
    );
  }
}
