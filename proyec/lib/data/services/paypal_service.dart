// lib/data/services/paypal_service.dart
//
// Integración con PayPal Sandbox usando la API REST "Orders v2".
// Flujo: obtener access token (OAuth2) -> crear orden -> el usuario aprueba
// en la web de PayPal -> capturar la orden para completar el cobro.
//
// Reemplaza la integración anterior basada en el endpoint clásico
// "cgi-bin/webscr" (NVP/Classic API), que está descontinuado y que además
// no verificaba nada real: solo abría una URL y, tras una espera fija,
// asumía que el pago se había completado. Con Orders v2, `captureOrder()`
// consulta a PayPal el estado real de la orden antes de confirmar la reserva.
//
// ⚠️ IMPORTANTE (seguridad):
// El `clientSecret` está incluido aquí SOLO porque este proyecto es una
// entrega académica que corre contra el entorno de pruebas (Sandbox) de
// PayPal, donde no se mueve dinero real. En una app de producción, el
// clientSecret nunca debe viajar dentro del cliente Flutter (se puede
// extraer del APK/bundle); las llamadas a /oauth2/token y /v2/checkout/orders
// deberían hacerse desde un backend propio (por ejemplo, una Cloud Function
// de Firebase) que guarde el secret de forma segura.
//
// Cómo obtener tus credenciales de Sandbox:
// 1. Entra a https://developer.paypal.com y crea/inicia sesión.
// 2. Dashboard -> Apps & Credentials -> modo "Sandbox".
// 3. "Create App" -> copia el Client ID y el Secret.
// 4. Pégalos abajo en PayPalConfig (o pásalos por --dart-define, ver nota).

import 'dart:convert';

import 'package:http/http.dart' as http;

class PayPalConfig {
  const PayPalConfig._();

  /// Client ID de tu app de Sandbox en https://developer.paypal.com
  ///
  /// Puedes dejarlo escrito aquí para pruebas locales, o proveerlo al compilar
  /// con: flutter run --dart-define=PAYPAL_CLIENT_ID=xxxx
  static const String clientId = String.fromEnvironment(
    'PAYPAL_CLIENT_ID',
    defaultValue: 'PON_AQUI_TU_SANDBOX_CLIENT_ID',
  );

  /// Secret de tu app de Sandbox (ver advertencia de seguridad arriba).
  static const String clientSecret = String.fromEnvironment(
    'PAYPAL_CLIENT_SECRET',
    defaultValue: 'PON_AQUI_TU_SANDBOX_SECRET',
  );

  /// Host de la API de Sandbox. Para producción sería api-m.paypal.com,
  /// pero este proyecto solo debe usar Sandbox.
  static const String baseUrl = 'https://api-m.sandbox.paypal.com';

  /// PayPal exige estas URLs aunque no se navegue realmente a ellas, porque
  /// el checkout se abre en el navegador del sistema (ver _payWithPaypalSandbox
  /// en main.dart).
  static const String returnUrl = 'https://alojago.web.app/paypal-return';
  static const String cancelUrl = 'https://alojago.web.app/paypal-cancel';

  static bool get isConfigured =>
      clientId.isNotEmpty &&
      clientSecret.isNotEmpty &&
      !clientId.startsWith('PON_AQUI') &&
      !clientSecret.startsWith('PON_AQUI');
}

class PayPalException implements Exception {
  const PayPalException(this.message);
  final String message;
  @override
  String toString() => message;
}

class PayPalOrder {
  const PayPalOrder({required this.orderId, required this.approveUrl});
  final String orderId;
  final String approveUrl;
}

class PayPalService {
  PayPalService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<String> _getAccessToken() async {
    if (!PayPalConfig.isConfigured) {
      throw const PayPalException(
        'PayPal no está configurado. Agrega tu Client ID y Secret de Sandbox '
        'en lib/data/services/paypal_service.dart (PayPalConfig).',
      );
    }
    final basicAuth = base64Encode(
      utf8.encode('${PayPalConfig.clientId}:${PayPalConfig.clientSecret}'),
    );
    late final http.Response response;
    try {
      response = await _client.post(
        Uri.parse('${PayPalConfig.baseUrl}/v1/oauth2/token'),
        headers: {
          'Authorization': 'Basic $basicAuth',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {'grant_type': 'client_credentials'},
      );
    } catch (_) {
      throw const PayPalException(
        'No se pudo conectar con PayPal. Revisa tu conexión a internet.',
      );
    }
    if (response.statusCode != 200) {
      throw PayPalException(
        'No se pudo autenticar con PayPal (HTTP ${response.statusCode}).',
      );
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final token = data['access_token'] as String?;
    if (token == null) {
      throw const PayPalException('PayPal no devolvió un token válido.');
    }
    return token;
  }

  /// Crea una orden de PayPal por [amountUsd] y devuelve su id y el enlace
  /// de aprobación (approveUrl) al que hay que llevar al usuario.
  Future<PayPalOrder> createOrder({
    required double amountUsd,
    required String description,
  }) async {
    final token = await _getAccessToken();
    late final http.Response response;
    try {
      response = await _client.post(
        Uri.parse('${PayPalConfig.baseUrl}/v2/checkout/orders'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'intent': 'CAPTURE',
          'purchase_units': [
            {
              'description': description,
              'amount': {
                'currency_code': 'USD',
                'value': amountUsd.toStringAsFixed(2),
              },
            },
          ],
          'application_context': {
            'brand_name': 'AlojaGo',
            'return_url': PayPalConfig.returnUrl,
            'cancel_url': PayPalConfig.cancelUrl,
            'user_action': 'PAY_NOW',
            'shipping_preference': 'NO_SHIPPING',
          },
        }),
      );
    } catch (_) {
      throw const PayPalException(
        'No se pudo crear la orden en PayPal. Revisa tu conexión a internet.',
      );
    }
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw PayPalException(
        'No se pudo crear la orden de PayPal (HTTP ${response.statusCode}).',
      );
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final links = (data['links'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final approveLink = links.firstWhere(
      (link) => link['rel'] == 'approve',
      orElse: () => const <String, dynamic>{},
    );
    final approveUrl = approveLink['href'] as String?;
    final orderId = data['id'] as String?;
    if (approveUrl == null || orderId == null) {
      throw const PayPalException(
        'PayPal no devolvió un enlace de aprobación para la orden.',
      );
    }
    return PayPalOrder(orderId: orderId, approveUrl: approveUrl);
  }

  /// Captura (cobra) una orden que el usuario ya aprobó en la web de PayPal.
  /// Devuelve true si el estado final de la orden es COMPLETED.
  Future<bool> captureOrder(String orderId) async {
    final token = await _getAccessToken();
    late final http.Response response;
    try {
      response = await _client.post(
        Uri.parse(
          '${PayPalConfig.baseUrl}/v2/checkout/orders/$orderId/capture',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
    } catch (_) {
      throw const PayPalException(
        'No se pudo confirmar el pago con PayPal. Revisa tu conexión a internet.',
      );
    }
    // 422 UNPROCESSABLE_ENTITY con "ORDER_ALREADY_CAPTURED" también cuenta
    // como éxito: significa que la captura ya se había realizado antes.
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['status'] == 'COMPLETED';
    }
    if (response.statusCode == 422 &&
        response.body.contains('ORDER_ALREADY_CAPTURED')) {
      return true;
    }
    return false;
  }
}
