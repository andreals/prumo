// Smoke test: with no session and no Firebase project configured, the app
// boots straight into the dev-mode login screen instead of crashing.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prumo/main.dart';

void main() {
  testWidgets('boots to the dev-mode login screen when signed out', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PrumoApp()));
    await tester.pumpAndSettle();

    expect(find.text('Prumo'), findsOneWidget);
    expect(find.text('Entrar (dev)'), findsOneWidget);
  });
}
