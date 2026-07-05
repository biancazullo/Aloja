import 'dart:convert'; // Para convertir la imagen a texto (Base64)
import 'dart:typed_data'; // Para manejar los bytes de la imagen en Web
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // Selector de imágenes

import 'data/repositories/auth_repository.dart';
import 'data/services/operator_request_service.dart';
import 'domain/models/app_user.dart';
import 'ui/features/auth/view_models/auth_view_model.dart';
import 'ui/features/support/support_page.dart';

class ProfilePage extends StatefulWidget {
  final Map<String, String> userData;
  final AuthRepository? authRepository;

  const ProfilePage({super.key, required this.userData, this.authRepository});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Map<String, String> _currentUserData;

  // Controladores para el formulario de edición
  late TextEditingController _nameController;
  late TextEditingController _cedulaController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _birthdayController;
  final _editFormKey = GlobalKey<FormState>();
  String _selectedGender = 'Otro';
  late final AuthViewModel _viewModel;
  final _operatorRequestService = OperatorRequestService();

  // Variable para almacenar los bytes de la foto de perfil
  Uint8List? _profileImageBytes;

  // Variable de estado para alternar entre el Menú y el Formulario de Edición
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _currentUserData = Map<String, String>.from(widget.userData);
    _viewModel = AuthViewModel(
      authRepository: widget.authRepository ?? FirebaseAuthRepository(),
    );
    _viewModel.addListener(_onViewModelChanged);

    _nameController = TextEditingController(
      text: _currentUserData['name'] ?? '',
    );
    _cedulaController = TextEditingController(
      text: _currentUserData['cedula'] ?? '',
    );
    _emailController = TextEditingController(
      text: _currentUserData['email'] ?? '',
    );
    _phoneController = TextEditingController(
      text: _currentUserData['phone'] ?? '',
    );
    _birthdayController = TextEditingController(
      text: _currentUserData['birthday'] ?? '01/01/1995',
    );
    _selectedGender = _currentUserData['gender'] ?? 'Otro';

    // Si ya existe una foto guardada, la decodificamos
    if (_currentUserData['profileImage'] != null &&
        _currentUserData['profileImage']!.isNotEmpty) {
      _profileImageBytes = base64Decode(_currentUserData['profileImage']!);
    }

    if (_currentUserData['hasUnreadOperatorPin'] == 'true') {
      _operatorRequestService.markOperatorPinSeen(_currentUserData['id'] ?? '');
      _currentUserData['hasUnreadOperatorPin'] = 'false';
    }
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cedulaController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _birthdayController.dispose();
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    super.dispose();
  }

  // Función para abrir el selector de archivos
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (image != null) {
      final Uint8List imageBytes = await image.readAsBytes();
      setState(() {
        _profileImageBytes = imageBytes;
        _currentUserData['profileImage'] = base64Encode(imageBytes);
      });
    }
  }

  Widget _buildMenuButton({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(35),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(35),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: const Color(0xFFE2E6D7), width: 1),
          ),
          child: Row(
            children: [
              Icon(icon, size: 32, color: const Color(0xFF5A5A5A)),
              const SizedBox(width: 20),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF5A5A5A),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  AppUser _currentAppUser() {
    final role = UserRole.values.firstWhere(
      (role) => role.name == (_currentUserData['role'] ?? 'traveler'),
      orElse: () => UserRole.traveler,
    );
    return AppUser(
      id: _currentUserData['id'] ?? '',
      name: _currentUserData['name'] ?? '',
      email: _currentUserData['email'] ?? '',
      cedula: _currentUserData['cedula'] ?? '',
      phone: _currentUserData['phone'] ?? '',
      gender: _currentUserData['gender'] ?? '',
      birthday: _currentUserData['birthday'] ?? '',
      profileImage: _currentUserData['profileImage'] ?? '',
      role: role,
      operatorPin: _currentUserData['operatorPin'] ?? '',
      hasUnreadOperatorPin: _currentUserData['hasUnreadOperatorPin'] == 'true',
      operatorRequestStatus: _currentUserData['operatorRequestStatus'] ?? '',
    );
  }

  Future<void> _showOperatorRequestDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Solicitud de operador'),
        content: const Text('Esta función será revisada por el administrador'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Solicitar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _operatorRequestService.submit(_currentAppUser());
    if (!mounted) return;
    setState(() {
      _currentUserData['operatorRequestStatus'] = 'pending';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Solicitud enviada al administrador'),
        backgroundColor: Color(0xFF1B4332),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width > 950;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F2),
      appBar: AppBar(
        toolbarHeight: 85,
        backgroundColor: const Color(0xFFE9EFE6),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Image.network(
                'https://i.postimg.cc/Zn66zqnm/Logo-aloja-en-png-sin-fondo.png',
                height: 55,
                fit: BoxFit.contain,
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_currentUserData),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1B4332),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text(
                  'Inicio',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: isDesktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 320, child: _buildUserCard()),
                      const SizedBox(width: 50),
                      Expanded(
                        child: _isEditing
                            ? _buildEditForm()
                            : _buildMenuOptions(),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      _buildUserCard(),
                      const SizedBox(height: 40),
                      _isEditing ? _buildEditForm() : _buildMenuOptions(),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // Widget del panel lateral del usuario (Aquí unificamos el botón de la cámara)
  Widget _buildUserCard() {
    String name = _currentUserData['name'] ?? 'Usuario';
    String email = _currentUserData['email'] ?? 'correo@unimet.edu.ve';
    String phone = _currentUserData['phone'] ?? '+58 --- -------';
    String birthday = _currentUserData['birthday'] ?? 'dd/mm/aaaa';
    String operatorPin = _currentUserData['operatorPin'] ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 35),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Stack dinámico: si está editando, añade el botón flotante de la cámara en la tarjeta izquierda
          Stack(
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(
                  color: Color(0xFFE5E5E5),
                  shape: BoxShape.circle,
                ),
                child: _profileImageBytes != null
                    ? ClipOval(
                        child: Image.memory(
                          _profileImageBytes!,
                          fit: BoxFit.cover,
                        ),
                      )
                    : const Icon(
                        Icons.person,
                        size: 70,
                        color: Color(0xFF656565),
                      ),
              ),
              if (_isEditing) // SOLO muestra la cámara si estamos en la pantalla de editar
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: InkWell(
                    onTap: _pickImage,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFF2A6248),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF222222),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 35),

          _buildCardInfoRow('Nacimiento:', birthday),
          _buildCardInfoRow('Teléfono:', phone),
          _buildCardInfoRow(
            'Contraseña:',
            '*********',
            trailing: const Icon(
              Icons.visibility_off_outlined,
              size: 18,
              color: Colors.black54,
            ),
          ),
          _buildCardInfoRow('Sitios Reservados:', '0'),
          if (operatorPin.isNotEmpty)
            _buildCardInfoRow('PIN operador:', operatorPin),

          const SizedBox(height: 40),

          TextButton.icon(
            onPressed: () async {
              await _viewModel.logout();
              if (mounted) Navigator.of(context).pop({'action': 'logout'});
            },
            icon: const Icon(Icons.exit_to_app, color: Color(0xFFC84B22)),
            label: const Text(
              'Cerrar Sesión',
              style: TextStyle(
                color: Color(0xFFC84B22),
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardInfoRow(String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            '$label ',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _buildMenuOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text(
          'Gestiona tu cuenta',
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 35),
        _buildMenuButton(
          icon: Icons.settings,
          title: 'Editar perfil de usuario',
          onTap: () {
            setState(() {
              _nameController.text = _currentUserData['name'] ?? '';
              _cedulaController.text = _currentUserData['cedula'] ?? '';
              _emailController.text = _currentUserData['email'] ?? '';
              _phoneController.text = _currentUserData['phone'] ?? '';
              _birthdayController.text =
                  _currentUserData['birthday'] ?? '01/01/1995';
              _selectedGender = _currentUserData['gender'] ?? 'Otro';
              _isEditing = true;
            });
          },
        ),
        _buildMenuButton(
          icon: Icons.support_agent_rounded,
          title: 'Contacto con el servicio técnico al cliente',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => SupportPage(user: _currentAppUser()),
            ),
          ),
        ),
        if ((_currentUserData['role'] ?? 'traveler') != 'admin' &&
            (_currentUserData['role'] ?? 'traveler') != 'operator')
          _buildMenuButton(
            icon: Icons.engineering_rounded,
            title: 'Solicitud de operador',
            onTap: _showOperatorRequestDialog,
          ),
        if ((_currentUserData['operatorRequestStatus'] ?? '') == 'pending' &&
            (_currentUserData['role'] ?? 'traveler') != 'admin' &&
            (_currentUserData['role'] ?? 'traveler') != 'operator')
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Tu solicitud está pendiente de revisión.',
              style: TextStyle(color: Colors.black54),
            ),
          ),
        if ((_currentUserData['operatorRequestStatus'] ?? '') == 'rejected' &&
            (_currentUserData['role'] ?? 'traveler') != 'admin' &&
            (_currentUserData['role'] ?? 'traveler') != 'operator')
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Tu solicitud ha sido rechazada.',
              style: TextStyle(color: Colors.red),
            ),
          ),
      ],
    );
  }

  // Vista B: Formulario "Edita tu información" (Sin el círculo redundante del medio)
  Widget _buildEditForm() {
    return Container(
      padding: const EdgeInsets.all(35),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Form(
        key: _editFormKey,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Color(0xFF1B4332)),
                onPressed: () {
                  // Evita el crash "_dependents.isEmpty is not true": si un
                  // campo del Form todavia tiene el foco, hay que quitarlo
                  // antes de desmontar el Form (que pasa al cambiar
                  // _isEditing a false y reconstruir con _buildMenuOptions()).
                  FocusScope.of(context).unfocus();
                  setState(() => _isEditing = false);
                },
              ),
              const Text(
                'Edita tu información',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B4332),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(left: 48, bottom: 35),
            child: Text(
              'Actualiza tu foto de perfil, nombre y datos de contacto.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ),

          _buildTextField(
            controller: _nameController,
            labelText: 'Nombre completo',
          ),
          _buildTextField(
            controller: _cedulaController,
            labelText: 'Cédula de identidad',
            readOnly: true,
          ),
          _buildTextField(
            controller: _emailController,
            labelText: 'Correo electrónico',
            readOnly: true,
          ),
          _buildTextField(
            controller: _phoneController,
            labelText: 'Teléfono',
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Ingresa tu teléfono';
              final digits = v.trim().replaceAll(RegExp(r'\D'), '');
              if (digits.length < 10 || digits.length > 11) {
                return 'Ingresa un teléfono válido (ej: 04148888888)';
              }
              return null;
            },
          ),

          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedGender,
              decoration: InputDecoration(
                labelText: 'Sexo',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              items: <String>['Masculino', 'Femenino', 'Otro'].map((
                String value,
              ) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (newValue) =>
                  setState(() => _selectedGender = newValue ?? 'Otro'),
            ),
          ),

          _buildTextField(
            controller: _birthdayController,
            labelText: 'Fecha de nacimiento',
            readOnly: true,
          ),

          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton(
              onPressed: () async {
                if (!_editFormKey.currentState!.validate()) return;
                // Evita el crash "_dependents.isEmpty is not true": al
                // guardar, _isEditing pasa a false y el Form se desmonta;
                // si un campo todavia tiene el foco, hay que quitarlo antes.
                FocusScope.of(context).unfocus();
                final updatedUser = AppUser(
                  id: _currentUserData['id'] ?? '',
                  name: _nameController.text.trim(),
                  // La cédula, el correo y la fecha de nacimiento no son
                  // editables: siempre se conserva el valor original guardado,
                  // sin importar lo que tengan los controladores del formulario.
                  cedula: _currentUserData['cedula'] ?? '',
                  email: _currentUserData['email'] ?? '',
                  phone: _phoneController.text.trim(),
                  birthday: _currentUserData['birthday'] ?? '',
                  gender: _selectedGender,
                  profileImage: _profileImageBytes != null
                      ? base64Encode(_profileImageBytes!)
                      : (_currentUserData['profileImage'] ?? ''),
                  role: _currentAppUser().role,
                  operatorPin: _currentUserData['operatorPin'] ?? '',
                  hasUnreadOperatorPin:
                      _currentUserData['hasUnreadOperatorPin'] == 'true',
                  operatorRequestStatus:
                      _currentUserData['operatorRequestStatus'] ?? '',
                );

                final savedUser = await _viewModel.updateProfile(updatedUser);
                if (!mounted) return;

                if (savedUser == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        _viewModel.errorMessage ?? 'Error al guardar',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                setState(() {
                  _currentUserData = savedUser.toProfileMap();
                  _isEditing = false;
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Cambios guardados con éxito'),
                    backgroundColor: Color(0xFF1B4332),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2A6248),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: const Text(
                'Guardar cambios',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    IconData? suffixIcon,
    VoidCallback? onSuffixTap,
    bool readOnly = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        enabled: !readOnly,
        validator: validator,
        style: TextStyle(color: readOnly ? Colors.black54 : Colors.black87),
        decoration: InputDecoration(
          labelText: labelText,
          labelStyle: const TextStyle(color: Color(0xFF5A5A5A)),
          helperText: readOnly ? 'No se puede modificar' : null,
          filled: readOnly,
          fillColor: readOnly ? const Color(0xFFEDEDED) : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
          suffixIcon: readOnly
              ? const Icon(Icons.lock_outline, color: Colors.black38)
              : (suffixIcon != null
                    ? IconButton(
                        icon: Icon(suffixIcon, color: const Color(0xFF1B4332)),
                        onPressed: onSuffixTap,
                      )
                    : null),
        ),
      ),
    );
  }

}
