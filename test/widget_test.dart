import 'package:flutter_test/flutter_test.dart';

import 'package:smart_community/main.dart';

void main() {
  testWidgets('App renders MainShell smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SmartCommunityApp());
    // Wait for go_router to complete initial navigation.
    await tester.pumpAndSettle();

    // Verify some tabs are present by their label (MainShell uses custom Row)
    expect(find.text('MAPA'), findsOneWidget);
    expect(find.text('REPORTES'), findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);
  });
}
