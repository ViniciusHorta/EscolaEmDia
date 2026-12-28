import 'package:flutter/material.dart';
import '../../../core/theme/area_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_badge.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../family/domain/family_models.dart';
import '../data/worksheet_service.dart';
import '../domain/worksheet_models.dart';

/// Pergunta em edição. Converte de e para o formato das fichas ({id, type, prompt, options, correctAnswer, explanation}).
class _EditableQuestion {
  _EditableQuestion.from(Map q)
      : type = '${q['type']}',
        prompt = TextEditingController(text: '${q['prompt'] ?? ''}'),
        explanation = TextEditingController(text: '${q['explanation'] ?? ''}'),
        options = [
          for (final o in (q['options'] is List ? q['options'] as List : const []))
            TextEditingController(text: o is Map ? '${o['text'] ?? ''}' : ''),
        ] {
    final options0 = q['options'] is List ? q['options'] as List : const [];
    final at = options0.indexWhere((o) => o is Map && o['id'] == q['correctAnswer']);
    correct = at < 0 ? 0 : at;
    truth = q['correctAnswer'] == true;
  }
  final String type;
  final TextEditingController prompt, explanation;
  final List<TextEditingController> options;
  int correct = 0;
  bool truth = true;

  bool get isChoice => type == 'multiple-choice';
  bool get isTrueFalse => type == 'true_false';
  String get typeLabel => isChoice ? 'Escolha múltipla' : isTrueFalse ? 'Verdadeiro ou falso' : 'Resposta escrita';

  /// Texto do problema (null = pergunta válida).
  String? problem() {
    if (prompt.text.trim().isEmpty) return 'tem o enunciado vazio';
    if (isChoice) {
      final texts = options.map((o) => o.text.trim().toLowerCase()).toList();
      if (texts.any((t) => t.isEmpty)) return 'tem uma opção vazia';
      if (texts.toSet().length != texts.length) return 'tem opções repetidas';
    }
    return null;
  }

  Map<String, dynamic> toJson(int index) {
    final base = <String, dynamic>{'id': 'q${index + 1}', 'type': type, 'prompt': prompt.text.trim()};
    if (explanation.text.trim().isNotEmpty) base['explanation'] = explanation.text.trim();
    if (isChoice) {
      const letters = 'abcdef';
      base['options'] = [for (var i = 0; i < options.length; i++) {'id': letters[i], 'text': options[i].text.trim()}];
      base['correctAnswer'] = letters[correct];
    } else if (isTrueFalse) {
      base['correctAnswer'] = truth;
    }
    return base;
  }

  void dispose() {
    prompt.dispose();
    explanation.dispose();
    for (final o in options) {
      o.dispose();
    }
  }
}

/// O responsável vê a ficha gerada pela IA e corrige o que quiser (título, enunciados, opções, respostas certas,
/// perguntas a retirar) antes de a disponibilizar à criança. Nada chega à criança até tocar em «Disponibilizar».
class AiDraftReviewPage extends StatefulWidget {
  const AiDraftReviewPage({super.key, required this.child, required this.draft, required this.service, required this.onClose, required this.onPublished});
  final ChildProfile child;
  final AiWorksheetDraft draft;
  final WorksheetService service;
  /// Sai sem disponibilizar (o rascunho fica guardado para continuar mais tarde).
  final VoidCallback onClose;
  final void Function(AiMix mix) onPublished;
  @override
  State<AiDraftReviewPage> createState() => _AiDraftReviewPageState();
}

class _AiDraftReviewPageState extends State<AiDraftReviewPage> {
  late final TextEditingController title = TextEditingController(text: widget.draft.title);
  late final TextEditingController instructions = TextEditingController(text: '${widget.draft.content['instructions'] ?? ''}');
  late final TextEditingController text = TextEditingController(text: '${widget.draft.content['text'] ?? ''}');
  late final List<_EditableQuestion> questions = [
    for (final q in (widget.draft.content['questions'] as List).whereType<Map>()) _EditableQuestion.from(q),
  ];
  bool busy = false, dirty = false;
  String? error;
  String writtenAnswerMode = 'typed';

  @override
  void dispose() {
    title.dispose();
    instructions.dispose();
    text.dispose();
    for (final q in questions) {
      q.dispose();
    }
    super.dispose();
  }

  void touch(VoidCallback change) => setState(() {
        dirty = true;
        error = null;
        change();
      });

  String? validate() {
    if (title.text.trim().isEmpty) return 'Dá um título à ficha.';
    if (questions.isEmpty) return 'A ficha precisa de pelo menos 1 pergunta.';
    for (var i = 0; i < questions.length; i++) {
      final p = questions[i].problem();
      if (p != null) return 'A pergunta ${i + 1} $p.';
    }
    return null;
  }

  Map<String, dynamic> buildContent() => {
        if (instructions.text.trim().isNotEmpty) 'instructions': instructions.text.trim(),
        if (text.text.trim().isNotEmpty) 'text': text.text.trim(),
        'questions': [for (var i = 0; i < questions.length; i++) questions[i].toJson(i)],
      };

  Future<bool> save() async {
    final problem = validate();
    if (problem != null) {
      setState(() => error = problem);
      return false;
    }
    try {
      await widget.service.saveAiDraft(widget.child.id, widget.draft.requestId, title: title.text.trim(), content: buildContent());
      if (mounted) setState(() => dirty = false);
      return true;
    } on WorksheetException catch (failure) {
      if (mounted) setState(() => error = failure.message);
      return false;
    }
  }

  Future<void> saveOnly() async {
    if (busy) return;
    setState(() => busy = true);
    final ok = await save();
    if (mounted) {
      setState(() => busy = false);
      if (ok) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Alterações guardadas.')));
    }
  }

  Future<void> publish() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (dirty && !await save()) return;
      final hasWritten = questions.any((q) => !q.isChoice && !q.isTrueFalse);
      await widget.service.publishAiDraft(widget.child.id, widget.draft.requestId,
          writtenAnswerMode: hasWritten ? writtenAnswerMode : 'typed');
      // O resumo mostra a ficha como ficou depois das correções do responsável.
      final mix = AiMix(
        choice: questions.where((q) => q.isChoice).length,
        trueFalse: questions.where((q) => q.isTrueFalse).length,
        open: questions.where((q) => !q.isChoice && !q.isTrueFalse).length);
      if (mounted) widget.onPublished(mix);
    } on WorksheetException catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> leave() async {
    if (busy) return;
    if (dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Sair sem guardar?'),
          content: const Text('Tens alterações por guardar. A ficha fica guardada como estava e podes continuar a rever mais tarde.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Continuar a editar')),
            TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Sair')),
          ],
        ),
      );
      if (discard != true) return;
    }
    widget.onClose();
  }

  /// Deita fora a ficha por disponibilizar para o responsável gerar outra. O primeiro descarte não gasta crédito.
  Future<void> discardDraft() async {
    if (busy) return;
    final free = widget.draft.discardFree;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Descartar esta ficha?'),
        content: Text(free
            ? 'A ficha é apagada e não chega à criança. Este descarte não gasta crédito: podes gerar outra logo a seguir.'
            : 'A ficha é apagada e não chega à criança. Atenção: já usaste o descarte gratuito, por isso esta ficha conta como gerada.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Manter')),
          TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Descartar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final refunded = await widget.service.discardAiDraft(widget.child.id, widget.draft.requestId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(refunded ? 'Ficha descartada. Não gastaste crédito.' : 'Ficha descartada.')));
      widget.onClose();
    } on WorksheetException catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> removeQuestion(int index) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Retirar a pergunta ${index + 1}?'),
        content: Text(questions[index].prompt.text.trim().isEmpty ? 'A pergunta sai da ficha.' : '«${questions[index].prompt.text.trim()}» sai da ficha.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Manter')),
          TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Retirar')),
        ],
      ),
    );
    if (ok == true) touch(() => questions.removeAt(index).dispose());
  }

  InputDecoration fieldDecoration(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: context.area.soft,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: context.area.primary, width: 2)),
      );

  Widget questionCard(int index) {
    final q = questions[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            CircleAvatar(radius: 14, backgroundColor: context.area.primary,
                child: Text('${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13))),
            const SizedBox(width: 10),
            Expanded(child: Text(q.typeLabel, style: TextStyle(fontWeight: FontWeight.w700, color: context.area.primary))),
            IconButton(tooltip: 'Retirar a pergunta ${index + 1}', onPressed: busy ? null : () => removeQuestion(index),
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.muted)),
          ]),
          const SizedBox(height: 8),
          TextField(
            key: ValueKey('prompt-$index-${identityHashCode(q)}'),
            controller: q.prompt, enabled: !busy, minLines: 2, maxLines: 6, maxLength: 800,
            onChanged: (_) => touch(() {}),
            decoration: fieldDecoration('Enunciado'),
          ),
          if (q.isChoice) ...[
            const SizedBox(height: 4),
            const Text('Toca no círculo para marcar a resposta certa.', style: TextStyle(fontSize: 13, color: AppColors.muted)),
            const SizedBox(height: 6),
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  IconButton(
                    tooltip: q.correct == i ? 'Resposta certa' : 'Marcar como resposta certa',
                    onPressed: busy ? null : () => touch(() => q.correct = i),
                    icon: Icon(q.correct == i ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: q.correct == i ? AppColors.success : AppColors.muted),
                  ),
                  Expanded(child: TextField(
                    key: ValueKey('option-$index-$i-${identityHashCode(q.options[i])}'),
                    controller: q.options[i], enabled: !busy, maxLength: 300, onChanged: (_) => touch(() {}),
                    decoration: fieldDecoration('Opção ${'abcdef'[i].toUpperCase()}'),
                  )),
                  if (q.options.length > 2)
                    IconButton(
                      tooltip: 'Retirar a opção ${'abcdef'[i].toUpperCase()}',
                      onPressed: busy ? null : () => touch(() {
                        q.options.removeAt(i).dispose();
                        if (q.correct == i) {
                          q.correct = 0;
                        } else if (q.correct > i) {
                          q.correct--;
                        }
                      }),
                      icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                    ),
                ]),
              ),
            if (q.options.length < 6)
              Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                onPressed: busy ? null : () => touch(() => q.options.add(TextEditingController())),
                icon: const Icon(Icons.add_rounded), label: const Text('Acrescentar opção'))),
          ],
          if (q.isTrueFalse) ...[
            const SizedBox(height: 8),
            const Text('A afirmação é:', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
            const SizedBox(height: 6),
            Wrap(spacing: 10, children: [
              ChoiceChip(label: const Text('Verdadeira'), selected: q.truth, onSelected: busy ? null : (_) => touch(() => q.truth = true)),
              ChoiceChip(label: const Text('Falsa'), selected: !q.truth, onSelected: busy ? null : (_) => touch(() => q.truth = false)),
            ]),
          ],
          const SizedBox(height: 10),
          TextField(
            key: ValueKey('explanation-$index-${identityHashCode(q)}'),
            controller: q.explanation, enabled: !busy, minLines: 1, maxLines: 4, maxLength: 1000, onChanged: (_) => touch(() {}),
            decoration: fieldDecoration(q.isChoice || q.isTrueFalse ? 'Explicação mostrada na correção' : 'Resposta esperada e critérios (só para ti)'),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.child.displayName;
    final hasWritten = questions.any((q) => !q.isChoice && !q.isTrueFalse);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 640 ? 16.0 : 32.0;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) leave();
      },
      child: Scaffold(
        backgroundColor: context.area.background,
        body: Column(children: [
          SafeArea(bottom: false, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(padding: const EdgeInsets.fromLTRB(8, 6, 16, 8), child: Row(children: [
              IconButton(onPressed: busy ? null : leave, tooltip: 'Voltar', iconSize: 28, icon: const Icon(Icons.arrow_back_rounded)),
              const SizedBox(width: 4),
              const Expanded(child: Text('Rever a ficha', maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.text))),
            ]))))),
          Expanded(child: SingleChildScrollView(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 32), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                AppBadge(label: 'Para $name • ${widget.child.schoolYear}.º ano', icon: Icons.workspace_premium_rounded, background: context.area.soft, color: AppColors.text),
                if (widget.draft.subjectName != null)
                  AppBadge(label: [widget.draft.subjectName, widget.draft.topicName, widget.draft.contentName].whereType<String>().join(' • '), icon: Icons.menu_book_rounded),
              ]),
              const SizedBox(height: 14),
              const Text('Confere a ficha antes de a enviar', style: TextStyle(fontSize: 26, height: 1.2, fontWeight: FontWeight.w800, color: AppColors.text)),
              const SizedBox(height: 8),
              _Note(icon: Icons.warning_amber_rounded, text: 'Feita por IA, pode ter erros. Confere e corrige o que precisares.'),
              const SizedBox(height: 6),
              _Note(icon: Icons.visibility_off_outlined, text: '$name só vê a ficha depois de tocares em «Disponibilizar».'),
              const SizedBox(height: 18),
              TextField(controller: title, enabled: !busy, maxLength: 160, onChanged: (_) => touch(() {}), decoration: fieldDecoration('Título da ficha')),
              const SizedBox(height: 10),
              TextField(controller: instructions, enabled: !busy, minLines: 1, maxLines: 4, maxLength: 400, onChanged: (_) => touch(() {}),
                  decoration: fieldDecoration('Instruções para a criança', hint: 'Opcional')),
              if (text.text.trim().isNotEmpty || widget.draft.content['text'] != null) ...[
                const SizedBox(height: 10),
                TextField(controller: text, enabled: !busy, minLines: 4, maxLines: 14, maxLength: 4000, onChanged: (_) => touch(() {}),
                    decoration: fieldDecoration('Texto de apoio')),
              ],
              const SizedBox(height: 18),
              for (var i = 0; i < questions.length; i++) questionCard(i),
              if (questions.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Retiraste todas as perguntas. A ficha precisa de pelo menos 1.', style: TextStyle(color: AppColors.muted))),
              if (hasWritten) AppCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Onde responde às perguntas escritas?', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: const [ButtonSegment(value: 'typed', label: Text('Na app')), ButtonSegment(value: 'paper', label: Text('No caderno'))],
                  selected: {writtenAnswerMode},
                  onSelectionChanged: busy ? null : (s) => setState(() => writtenAnswerMode = s.first),
                ),
              ])),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: Semantics(liveRegion: true, child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.coralSoft, borderRadius: BorderRadius.circular(20)),
                child: Text(error!, style: const TextStyle(color: AppColors.text))))),
              const SizedBox(height: 20),
              AppButton(label: 'Disponibilizar para $name', icon: Icons.send_rounded, loading: busy, onPressed: busy ? null : publish),
              const SizedBox(height: 10),
              AppButton(label: 'Guardar alterações', variant: AppButtonVariant.neutral, onPressed: busy || !dirty ? null : saveOnly),
              const SizedBox(height: 10),
              AppButton(label: widget.draft.discardFree ? 'Descartar e gerar outra (grátis)' : 'Descartar e gerar outra',
                  icon: Icons.refresh_rounded, variant: AppButtonVariant.neutral, onPressed: busy ? null : discardDraft),
            ]))))),
          ),
        ]),
      ),
    );
  }
}

/// Aviso curto de uma linha, em letra pequena, com ícone.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 16, color: AppColors.muted)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.35, color: AppColors.muted))),
      ]);
}
