import 'package:flutter/material.dart';
import '../../../core/theme/area_palette.dart';
import '../../../shared/widgets/app_button.dart';
import '../data/notification_preferences_service.dart';

/// Área do responsável: liga ou desliga cada tipo de aviso.
class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key, required this.service});
  final NotificationPreferencesService service;

  static Future<void> open(BuildContext context, NotificationPreferencesService service) =>
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => InheritedTheme.captureAll(context, NotificationSettingsPage(service: service))));

  @override
  State<NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  // Só os avisos que a app já envia, por esta ordem.
  static const _known = <String, (String, String)>{
    'ficha_concluida': ('Ficha concluída', 'Quando uma criança termina uma ficha, para a poderes ver e rever.'),
    'lembrete_montar_ficha': (
      'Lembrete para montar uma ficha',
      'Quando passam uns dias sem fichas, para não perderes o ritmo. No máximo um aviso de cada vez.'
    ),
  };

  late Future<List<NotificationPreference>> preferences = widget.service.list();
  final saving = <String>{};
  final overrides = <String, bool>{};
  String? error;

  Future<void> toggle(String category, bool value) async {
    setState(() {
      overrides[category] = value;
      saving.add(category);
      error = null;
    });
    try {
      await widget.service.set(category, value);
    } on NotificationPreferencesException catch (failure) {
      if (!mounted) return;
      setState(() {
        overrides[category] = !value;
        error = failure.message;
      });
    } finally {
      if (mounted) setState(() => saving.remove(category));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.area.background,
        appBar: AppBar(title: const Text('Avisos'), backgroundColor: context.area.background),
        body: SafeArea(
            child: FutureBuilder<List<NotificationPreference>>(
          future: preferences,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final failure = snapshot.error;
              return Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(
                            failure is NotificationPreferencesException
                                ? failure.message
                                : 'Não foi possível ler os avisos.',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        AppButton(
                            label: 'Tentar novamente',
                            expand: false,
                            onPressed: () => setState(() => preferences = widget.service.list())),
                      ])));
            }
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final saved = {for (final p in snapshot.data!) p.category: p.enabled};
            return ListView(padding: const EdgeInsets.all(16), children: [
              const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                      'Escolhe que avisos queres receber neste e nos outros telemóveis ligados à tua conta. '
                      'Também tens de permitir notificações nas definições do telemóvel.')),
              for (final entry in _known.entries)
                SwitchListTile(
                  title: Text(entry.value.$1),
                  subtitle: Text(entry.value.$2),
                  value: overrides[entry.key] ?? saved[entry.key] ?? true,
                  onChanged: saving.contains(entry.key) ? null : (value) => toggle(entry.key, value),
                ),
              if (error != null)
                Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            ]);
          },
        )),
      );
}
