import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/config/app_config.dart';
import 'package:movexa/core/services/service_gate.dart';

void main() {
  testWidgets('ServiceGate hides the child when credentials are placeholders',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ServiceGate(
          service: ServiceKind.supabase,
          child: Text('cloud feature'),
        ),
      ),
    );

    expect(find.text('Not configured'), findsOneWidget);
    expect(find.text('cloud feature'), findsNothing);
    expect(find.text('SUPABASE_URL'), findsOneWidget);
    expect(find.text('SUPABASE_ANON_KEY'), findsOneWidget);
  });
}
