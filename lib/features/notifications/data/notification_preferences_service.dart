import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationPreference {
  const NotificationPreference(this.category, this.enabled);
  final String category;
  final bool enabled;
}

class NotificationPreferencesException implements Exception {
  const NotificationPreferencesException(this.message);
  final String message;
}

/// Interruptores de avisos por categoria (Edge Function `notifications`).
class NotificationPreferencesService {
  const NotificationPreferencesService(this.client);
  final SupabaseClient client;

  static const _path = 'notifications/v1/notifications/preferences';

  Future<Map<String, String>> _headers() async {
    var session = client.auth.currentSession;
    if (session?.isExpired == true) session = (await client.auth.refreshSession()).session;
    if (session == null) {
      throw const NotificationPreferencesException('A tua sessão terminou. Entra novamente na conta.');
    }
    return {'Authorization': 'Bearer ${session.accessToken}'};
  }

  Future<List<NotificationPreference>> list() async {
    try {
      final response = await client.functions.invoke(_path, method: HttpMethod.get, headers: await _headers());
      final data = response.data;
      final items = data is Map ? data['preferences'] : null;
      if (items is! List) throw const NotificationPreferencesException('Não foi possível ler os avisos.');
      return [
        for (final item in items)
          if (item is Map && item['category'] is String)
            NotificationPreference(item['category'] as String, item['enabled'] != false),
      ];
    } on FunctionException {
      throw const NotificationPreferencesException('Não foi possível ler os avisos. Tenta novamente.');
    }
  }

  Future<void> set(String category, bool enabled) async {
    try {
      await client.functions.invoke(_path,
          method: HttpMethod.put,
          body: {'category': category, 'enabled': enabled},
          headers: await _headers());
    } on FunctionException {
      throw const NotificationPreferencesException('Não foi possível guardar. Tenta novamente.');
    }
  }
}
