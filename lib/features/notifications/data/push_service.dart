// ignore_for_file: deprecated_member_use
// getToken/onTokenRefresh: o backend envia pelo token FCM classico (campo `token` da API v1);
// a API nova (register/onRegistered) devolve um ID de instalacao, que nao e o mesmo.
import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Destino aberto ao tocar numa notificação: a revisão de uma ficha ou o ecrã de montar ficha.
class PushTap {
  const PushTap.review(String this.attemptId) : route = 'review';
  const PushTap.prepare()
      : route = 'prepare',
        attemptId = null;
  final String route;
  final String? attemptId;
}

/// Notificações push (FCM) do responsável. Só Android e iOS: na web não faz nada.
/// O backend é a Edge Function `notifications`; o envio é feito no servidor.
class PushService {
  PushService(this.client);
  final SupabaseClient client;

  static const _askedKey = 'push_prompt_asked_v1';
  static bool _ready = false;
  static StreamSubscription<String>? _refreshSub;

  /// Destino pedido por um toque numa notificação (consumido pela área da família).
  static final ValueNotifier<PushTap?> openedTap = ValueNotifier<PushTap?>(null);

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Chamar uma vez no arranque. Falhas (ex.: ficheiros do Firebase em falta) desativam o push
  /// sem afetar o resto da app.
  static Future<void> init() async {
    if (!supported || _ready) return;
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
          alert: true, badge: false, sound: true);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);
      final initial = await messaging.getInitialMessage();
      if (initial != null) _handleTap(initial);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  static void _handleTap(RemoteMessage message) {
    final data = message.data;
    final id = data['attemptId'];
    if (data['route'] == 'review' && id is String && id.isNotEmpty) {
      openedTap.value = PushTap.review(id);
    } else if (data['route'] == 'prepare') {
      openedTap.value = const PushTap.prepare();
    }
  }

  Future<AuthorizationStatus> permissionStatus() async {
    if (!_ready) return AuthorizationStatus.denied;
    return (await FirebaseMessaging.instance.getNotificationSettings()).authorizationStatus;
  }

  /// A permissão de notificações do sistema está concedida neste aparelho.
  Future<bool> notificationsAllowed() async {
    final status = await permissionStatus();
    return status == AuthorizationStatus.authorized || status == AuthorizationStatus.provisional;
  }

  /// O pedido de permissão só deve aparecer depois do login, e uma vez.
  Future<bool> shouldAskPermission() async {
    if (!_ready) return false;
    if ((await permissionStatus()) != AuthorizationStatus.notDetermined) return false;
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_askedKey) ?? false);
  }

  Future<void> markAsked() async =>
      (await SharedPreferences.getInstance()).setBool(_askedKey, true);

  /// Pede a permissão ao sistema e, se concedida, regista o dispositivo.
  Future<bool> requestPermissionAndRegister() async {
    if (!_ready) return false;
    await markAsked();
    final settings = await FirebaseMessaging.instance.requestPermission();
    final granted = settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
    if (granted) await registerIfAllowed();
    return granted;
  }

  /// Regista (ou atualiza) o token deste dispositivo se o utilizador já deu permissão.
  Future<void> registerIfAllowed() async {
    if (!_ready) return;
    final status = await permissionStatus();
    if (status != AuthorizationStatus.authorized && status != AuthorizationStatus.provisional) {
      return;
    }
    try {
      final messaging = FirebaseMessaging.instance;
      // No iOS o token FCM só existe depois do token APNs.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        for (var i = 0; i < 10 && await messaging.getAPNSToken() == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
      final token = await messaging.getToken();
      if (token != null) await _send(HttpMethod.put, token);
      _refreshSub ??= messaging.onTokenRefresh.listen((t) => unawaited(_safeSend(t)));
    } catch (_) {}
  }

  /// Remove o dispositivo do servidor. Chamar ANTES de terminar a sessão.
  Future<void> unregister() async {
    if (!_ready) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _send(HttpMethod.delete, token);
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
  }

  Future<void> _safeSend(String token) async {
    try {
      await _send(HttpMethod.put, token);
    } catch (_) {}
  }

  Future<void> _send(HttpMethod method, String token) async {
    var session = client.auth.currentSession;
    if (session?.isExpired == true) session = (await client.auth.refreshSession()).session;
    if (session == null) return;
    await client.functions.invoke(
      'notifications/v1/notifications/device',
      method: method,
      body: {
        'token': token,
        if (method == HttpMethod.put)
          'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
      },
      headers: {'Authorization': 'Bearer ${session.accessToken}'},
    );
  }
}
