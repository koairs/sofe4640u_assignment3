import 'package:flutter_test/flutter_test.dart';
import 'package:sofe4640u_assignment3/main.dart';

void main() {
  testWidgets('Home screen shows the app name', (tester) async {
    await tester.pumpWidget(const RedLobsterApp());
    expect(find.text('Red Lobster Orders'), findsWidgets);
  });
}