import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:escola_em_dia/core/theme/app_theme.dart';
import 'package:escola_em_dia/features/family/domain/family_models.dart';
import 'package:escola_em_dia/features/reviews/data/pending_reviews_service.dart';
import 'package:escola_em_dia/features/billing/domain/billing_models.dart';
import 'package:escola_em_dia/features/reviews/domain/parent_review_models.dart';
import 'package:escola_em_dia/features/reviews/presentation/parent_dashboard.dart';
import 'package:escola_em_dia/features/worksheets/data/worksheet_service.dart';
import 'package:escola_em_dia/features/worksheets/domain/worksheet_models.dart';
import 'package:escola_em_dia/features/worksheets/presentation/prepare_worksheet_page.dart';

final client = SupabaseClient('http://localhost:1', 'k', authOptions: const AuthClientOptions(autoRefreshToken: false));
String? _token() => 'x';
void _none() {}

class FakeWorksheets extends WorksheetService {
  FakeWorksheets() : super(client, parentToken: _token, onParentLocked: _none);
  @override
  Future<List<SchoolSubject>> subjects({int? schoolYear}) async => const [];
  @override
  Future<ChildDailyAccess?> childAccess(String childId) async => null;
}

class FakeReviews extends PendingReviewsService {
  FakeReviews() : super(client, parentToken: _token, onParentLocked: _none);
  @override
  Future<List<PendingReview>> list(String familyId, {bool completed = false}) async => const [];
}

const names = ['Martim', 'Beatriz Maria', 'Afonso Henrique de Almeida', 'Inês'];
final kids = [
  for (var i = 0; i < names.length; i++)
    ChildProfile(id: 'c$i', familyId: 'f', displayName: names[i], schoolYear: 2 + i, avatarId: 'fox', plan: i.isEven ? 'premium' : 'free'),
];

void narrow(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Todas as crianças têm de estar dentro do ecrã (sem lista horizontal escondida) e sem overflow.
void expectAllVisible(WidgetTester tester) {
  for (final name in names) {
    final finder = find.text(name);
    expect(finder, findsOneWidget, reason: name);
    final rect = tester.getRect(finder);
    expect(rect.left >= 0 && rect.right <= 320, isTrue, reason: '$name fora do ecrã: $rect');
  }
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets('Preparar ficha: com 4 crianças num ecrã de 320 px todas aparecem', (tester) async {
    narrow(tester);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: PrepareWorksheetPage(
      children: kids, service: FakeWorksheets(), onClose: () {}, onViewChild: (_) async {})));
    await tester.pumpAndSettle();
    expectAllVisible(tester);
  });

  testWidgets('Painel de revisão: com 4 crianças num ecrã de 320 px todas aparecem', (tester) async {
    narrow(tester);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: Scaffold(body: ParentDashboard(
      familyId: 'f', children: kids, service: FakeReviews(), onReview: (_) {}, onEnterChild: (_) {}))));
    await tester.pumpAndSettle();
    expectAllVisible(tester);
  });
}
