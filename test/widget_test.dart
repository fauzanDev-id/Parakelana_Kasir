import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:parakelana_kasir/main.dart';
import 'package:parakelana_kasir/providers/auth_provider.dart';
import 'package:parakelana_kasir/providers/pos_provider.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => PosProvider()),
        ],
        child: const ParakelanaKasirApp(),
      ),
    );

    // Verify app compiles and runs. Since it starts with a loading indicator or login screen,
    // we just verify it exists.
    expect(find.byType(ParakelanaKasirApp), findsOneWidget);
  });
}
