import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:escola_em_dia/core/theme/app_theme.dart';
import 'package:escola_em_dia/features/family/domain/family_models.dart';
import 'package:escola_em_dia/features/worksheets/data/worksheet_service.dart';
import 'package:escola_em_dia/features/worksheets/domain/worksheet_models.dart';
import 'package:escola_em_dia/features/worksheets/presentation/ai_worksheet_page.dart';

const child = ChildProfile(id: 'c1', familyId: 'f1', displayName: 'Rita', schoolYear: 5, avatarId: 'fox', plan: 'premium');

class FakeAi extends WorksheetService {
  FakeAi({this.available = true, this.failWith, this.draft, this.trial = false}) : super(SupabaseClient('http://localhost:1', 'k',
    authOptions: const AuthClientOptions(autoRefreshToken: false)), parentToken: _token, onParentLocked: _none);
  static String? _token() => 'x';
  static void _none() {}
  final bool available;
  final bool trial;
  final WorksheetException? failWith;
  final AiDraftSummary? draft;
  final requests = <Map<String, Object?>>[];
  final saved = <Map<String, dynamic>>[];
  final published = <String>[];
  final discarded = <String>[];
  @override
  Future<List<SchoolSubject>> subjects({int? schoolYear}) async => const [SchoolSubject('s1', 'Matemática')];
  @override
  Future<List<SchoolTopic>> topics(String subjectId, int year) async => const [SchoolTopic('t1', 'Frações')];
  @override
  Future<List<TopicContent>> aiContents(String childId, String topicId) async => const [TopicContent('k1', 'Frações equivalentes')];
  @override
  Future<AiWorksheetStatus?> aiStatus(String childId) async => AiWorksheetStatus(
    plan: trial ? 'free' : 'premium', maxQuestions: trial ? 6 : 12, dailyLimit: 1, usedToday: available ? 0 : 1,
    available: available, draft: draft, trial: trial, trialTotal: 1, trialUsed: available ? 0 : 1);
  @override
  Future<AiWorksheetResult> createAiWorksheet(String childId, {required String subjectId, required String topicId,
      required int questionCount, required String requestId, String? contentId, String? details}) async {
    requests.add({'child': childId, 'subject': subjectId, 'topic': topicId, 'count': questionCount, 'id': requestId,
      'content': contentId, 'details': details});
    if (failWith != null) throw failWith!;
    return const AiWorksheetResult(requestId: 'r1', mix: AiMix(choice: 1, trueFalse: 1, short: 1, open: 0));
  }
  @override
  Future<AiWorksheetDraft> aiDraft(String childId, String requestId) async => AiWorksheetDraft(
    requestId: requestId, title: 'Frações — ficha IA', status: 'ready', discardFree: true, mix: const AiMix(choice: 1, trueFalse: 1, short: 1),
    subjectName: 'Matemática', topicName: 'Frações', content: {
      'instructions': 'Vamos praticar!',
      'questions': [
        {'id': 'q1', 'type': 'multiple-choice', 'prompt': 'Quanto é 1/2 de 10?', 'options': [
          {'id': 'a', 'text': '4'}, {'id': 'b', 'text': '5'}, {'id': 'c', 'text': '6'}], 'correctAnswer': 'b', 'explanation': 'Metade de 10.'},
        {'id': 'q2', 'type': 'true_false', 'prompt': '1/4 é maior que 1/2.', 'correctAnswer': false},
        {'id': 'q3', 'type': 'written', 'prompt': 'Metade de 8 é ____.', 'explanation': '4'},
      ]});
  @override
  Future<void> saveAiDraft(String childId, String requestId, {required String title, required Map<String, dynamic> content}) async {
    saved.add({'title': title, 'content': content});
  }
  @override
  Future<bool> discardAiDraft(String childId, String requestId) async {
    discarded.add(requestId);
    return true;
  }
  @override
  Future<AiMix> publishAiDraft(String childId, String requestId, {String writtenAnswerMode = 'typed'}) async {
    published.add('$requestId:$writtenAnswerMode');
    return const AiMix();
  }
}

Widget app(FakeAi service, {List<String>? viewed}) => MaterialApp(
  theme: AppTheme.light,
  home: AiWorksheetPage(child: child, service: service, onClose: () {}, onViewChild: (id) async => viewed?.add(id)));

void main() {
  detailsTests();
  test('AiWorksheetStatus e AiWorksheetResult lêem a resposta do servidor', () {
    final status = AiWorksheetStatus.tryParse({'plan': 'premium', 'maxQuestions': 12, 'dailyLimit': 1, 'usedToday': 1, 'available': false});
    expect(status!.isPremium, isTrue);
    expect(status.available, isFalse);
    expect(AiWorksheetStatus.tryParse({'plan': 'free'}), isNull);
    final result = AiWorksheetResult.tryParse({'requestId': 'r', 'mix': {'mc': 5, 'tf': 3, 'short': 2, 'open': 2}});
    expect(result!.mix.total, 12);
    expect(AiWorksheetResult.tryParse({'mix': {}}), isNull);
    expect(AiWorksheetStatus.tryParse({'plan': 'premium', 'maxQuestions': 12, 'dailyLimit': 1, 'draft': {'requestId': 'r', 'title': 'T'}})!.draft!.requestId, 'r');
  });

  Future<void> pickAndCreate(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.tap(find.text('Matemática'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar ficha com IA'));
    await tester.pumpAndSettle();
  }

  testWidgets('Criar gera um rascunho para rever: nada chega à criança até o responsável disponibilizar', (tester) async {
    _tallView(tester);
    final service = FakeAi();
    final viewed = <String>[];
    await tester.pumpWidget(app(service, viewed: viewed));
    await pickAndCreate(tester);
    expect(service.requests.single['count'], 12);
    expect(service.requests.single['topic'], 't1');
    // Rever: a ficha aparece completa e editável, e ainda não foi disponibilizada.
    expect(find.text('Confere a ficha antes de a enviar'), findsOneWidget);
    expect(find.text('Quanto é 1/2 de 10?'), findsOneWidget);
    expect(service.published, isEmpty);
    expect(find.text('Ficha pronta para Rita!'), findsNothing);
    await tester.tap(find.text('Disponibilizar para Rita'));
    await tester.pumpAndSettle();
    expect(service.saved, isEmpty, reason: 'sem alterações não há nada para guardar');
    expect(service.published, ['r1:typed']);
    expect(find.text('Ficha pronta para Rita!'), findsOneWidget);
    expect(find.text('1 escolha múltipla'), findsOneWidget);
    expect(find.text('1 resposta escrita'), findsOneWidget);
    await tester.tap(find.text('Ver o espaço de Rita'));
    await tester.pumpAndSettle();
    expect(viewed, ['c1']);
  });

  testWidgets('O responsável corrige enunciado, resposta certa e retira uma pergunta antes de disponibilizar', (tester) async {
    _tallView(tester);
    final service = FakeAi();
    await tester.pumpWidget(app(service));
    await pickAndCreate(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Quanto é 1/2 de 10?'), 'Quanto é metade de 12?');
    await tester.tap(find.byTooltip('Marcar como resposta certa').last); // opção C
    await tester.tap(find.text('Verdadeira'));
    await tester.tap(find.byTooltip('Retirar a pergunta 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retirar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Disponibilizar para Rita'));
    await tester.pumpAndSettle();
    final content = service.saved.single['content'] as Map;
    final questions = content['questions'] as List;
    expect(questions.length, 2);
    expect(questions[0]['prompt'], 'Quanto é metade de 12?');
    expect(questions[0]['correctAnswer'], 'c');
    expect(questions[1]['correctAnswer'], true);
    expect(content['instructions'], 'Vamos praticar!');
    expect(service.published, ['r1:typed']);
    expect(find.text('Ficha pronta para Rita!'), findsOneWidget);
    expect(find.text('1 resposta escrita'), findsNothing);
  });

  testWidgets('Pergunta com enunciado vazio impede de disponibilizar', (tester) async {
    _tallView(tester);
    final service = FakeAi();
    await tester.pumpWidget(app(service));
    await pickAndCreate(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Metade de 8 é ____.'), '   ');
    await tester.tap(find.text('Disponibilizar para Rita'));
    await tester.pumpAndSettle();
    expect(find.text('A pergunta 3 tem o enunciado vazio.'), findsOneWidget);
    expect(service.saved, isEmpty);
    expect(service.published, isEmpty);
  });

  testWidgets('Rascunho por rever de uma sessão anterior: oferece continuar', (tester) async {
    _tallView(tester);
    final service = FakeAi(available: false, draft: const AiDraftSummary(requestId: 'r9', title: 'Frações — ficha IA'));
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tens uma ficha por rever'), findsOneWidget);
    expect(find.textContaining('Já usaste as fichas com IA de hoje'), findsNothing);
    await tester.tap(find.text('Rever a ficha'));
    await tester.pumpAndSettle();
    expect(find.text('Confere a ficha antes de a enviar'), findsOneWidget);
  });

  testWidgets('Descartar o rascunho pede confirmação, não disponibiliza e volta ao formulário', (tester) async {
    _tallView(tester);
    final service = FakeAi(available: false, draft: const AiDraftSummary(requestId: 'r9', title: 'Frações — ficha IA'));
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rever a ficha'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Descartar e gerar outra (grátis)'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Descartar e gerar outra (grátis)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('não gasta crédito'), findsOneWidget);
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(service.discarded, ['r9']);
    expect(service.published, isEmpty);
    expect(find.text('Confere a ficha antes de a enviar'), findsNothing);
  });

  testWidgets('Plano Free: ficha de experiência com máximo do plano Free', (tester) async {
    _tallView(tester);
    final service = FakeAi(trial: true);
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    expect(find.text('Experiência grátis'), findsOneWidget);
    expect(find.textContaining('Experiência grátis: 1 ficha com IA, até 6 perguntas'), findsOneWidget);
    expect(find.text('7'), findsNothing);
    expect(find.text('6'), findsOneWidget);
  });

  testWidgets('Plano Free: experiência já usada mostra o convite ao Premium', (tester) async {
    _tallView(tester);
    final service = FakeAi(trial: true, available: false);
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    expect(find.textContaining('Já usaste a ficha de experiência com IA'), findsOneWidget);
  });

  testWidgets('Sem vaga hoje: avisa e não deixa criar', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = FakeAi(available: false);
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    expect(find.textContaining('Já usaste as fichas com IA de hoje'), findsOneWidget);
    await tester.tap(find.text('Matemática'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar ficha com IA'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(service.requests, isEmpty);
  });

  testWidgets('Erro do servidor mostra a mensagem e o pedido seguinte usa um identificador novo', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = FakeAi(failWith: const WorksheetException('Não foi possível criar a ficha agora.', code: 'AI_UNAVAILABLE'));
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Matemática'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar ficha com IA'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível criar a ficha agora.'), findsOneWidget);
    await tester.tap(find.text('Criar ficha com IA'));
    await tester.pumpAndSettle();
    expect(service.requests.length, 2);
    expect(service.requests[0]['id'], isNot(service.requests[1]['id']));
  });
}

void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void detailsTests() {
  testWidgets('Conteúdo e detalhes escritos pelo responsável seguem no pedido', (tester) async {
    _tallView(tester);
    final service = FakeAi();
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Matemática'));
    await tester.pumpAndSettle();
    expect(find.text('Conteúdo (opcional)'), findsNothing);
    await tester.tap(find.text('Frações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frações equivalentes'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Confunde com decimais  ');
    await tester.tap(find.text('Criar ficha com IA'));
    await tester.pumpAndSettle();
    expect(service.requests.single['content'], 'k1');
    expect(service.requests.single['details'], '  Confunde com decimais  ');
    expect(find.text('Confere a ficha antes de a enviar'), findsOneWidget);
  });
}
