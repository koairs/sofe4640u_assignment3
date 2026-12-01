import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofe4640u_assignment3/theme.dart';

void main() {
  testWidgets('App logo shows the seafood icon', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AppLogo())));
    expect(find.byIcon(Icons.set_meal), findsOneWidget);
  });
}