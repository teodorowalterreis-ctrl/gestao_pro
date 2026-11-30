import 'package:flutter_test/flutter_test.dart';
import 'package:gestao_comercial_pro/main.dart';

void main() {
  testWidgets('App arranca e mostra o Painel Executivo', (WidgetTester tester) async {
    await tester.pumpWidget(const GestaoComercialProApp());
    await tester.pumpAndSettle();

    expect(find.text('Gestão Comercial Pro'), findsOneWidget);
  });
}