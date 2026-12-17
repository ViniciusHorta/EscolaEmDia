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
  FakeAi({this.available = true, this.failWith}) : super(SupabaseClient('http://localhost:1', 'k',
    authOptions: const AuthClientOptions(autoRefreshToken: false)), parentToken: _token, onParentLocked: _none);
  static String? _token() => 'x';
  static void _none() {}
  final bool available;
  final WorksheetException? failWith;
  final requests = <Map<String, Object?>>[];
  @override
  Future<List<SchoolSubject>> subjects({int? schoolYear}) async => const [SchoolSubject('s1', 'Matemática')];
  @override
  Future<List<SchoolTopic>> topics(String subjectId, int year) async => const [SchoolTopic('t1', 'Frações')];
  @override
  Future<List<TopicContent>> aiContents(String childId, String topicId) async => const [TopicContent('k1', 'Frações equivalentes')];
  @override
  Future<AiWorksheetStatus?> aiStatus(String childId) async => AiWorksheetStatus(
    plan: 'premium', maxQuestions: 12, dailyLimit: 1, usedToday: available ? 0 : 1, available: available);
  @override
  Future<AiWorksheetResult> createAiWorksheet(String childId, {required String subjectId, required String topicId,
      required int questionCount, required String requestId, String? contentId, String? details}) async {
    requests.add({'child': childId, 'subject': subjectId, 'topic': topicId, 'count': questionCount, 'id': requestId,
      'content': contentId, 'details': details});
    if (failWith != null) throw failWith!;
    return const AiWorksheetResult(versionId: 'v1', choice: 5, trueFalse: 3, short: 2, open: 2);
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
    final result = AiWorksheetResult.tryParse({'worksheetVersionId': 'v', 'mix': {'mc': 5, 'tf': 3, 'short': 2, 'open': 2}});
    expect(result!.total, 12);
    expect(AiWorksheetResult.tryParse({'mix': {}}), isNull);
  });

  testWidgets('Escolher disciplina e tema cria a ficha com o máximo de perguntas e mostra o sorteio', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = FakeAi();
    final viewed = <String>[];
    await tester.pumpWidget(app(service, viewed: viewed));
    await tester.pumpAndSettle();
    expect(find.text('Criar ficha com IA'), findsOneWidget);
    await tester.tap(find.text('Matemática'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar ficha com IA'));
    await tester.pumpAndSettle();
    expect(service.requests.single['count'], 12);
    expect(service.requests.single['topic'], 't1');
    expect(find.text('Ficha pronta para Rita!'), findsOneWidget);
    expect(find.text('5 escolha múltipla'), findsOneWidget);
    expect(find.text('2 completar'), findsOneWidget);
    await tester.tap(find.text('Ver o espaço de Rita'));
    await tester.pumpAndSettle();
    expect(viewed, ['c1']);
  });

  testWidgets('Sem vaga hoje: avisa e não deixa criar', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = FakeAi(available: false);
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    expect(find.textContaining('Já criaste uma ficha com IA hoje'), findsOneWidget);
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
    expect(find.textContaining('Frações equivalentes'), findsWidgets);
  });
}
