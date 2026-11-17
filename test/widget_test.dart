import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/config/env.dart';

void main() {
  testWidgets('menampilkan flavor dan alamat server', (tester) async {
    const env = Env(flavor: Flavor.dev, baseUrl: 'http://10.0.2.2:8080');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [envProvider.overrideWithValue(env)],
        child: const IntervalApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Flavor: dev'), findsOneWidget);
    expect(find.text('Alamat server: http://10.0.2.2:8080'), findsOneWidget);
  });
}