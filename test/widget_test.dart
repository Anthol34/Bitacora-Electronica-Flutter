import 'package:bitacora_electronica_flutter/core/constants/app_constants.dart';
import 'package:bitacora_electronica_flutter/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Renderiza la pantalla inicial base de Bitácora Electrónica', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BitacoraBootstrapApp());

    expect(find.text(AppConstants.appTitle), findsOneWidget);
    expect(find.text(AppConstants.appSubtitle), findsOneWidget);
  });
}
