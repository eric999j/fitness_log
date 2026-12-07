import 'package:flutter_test/flutter_test.dart';

import 'package:fitness_log/app.dart';

void main() {
  testWidgets('shows onboarding for a new installation', (tester) async {
    await tester.pumpWidget(
      const BodyFatApp(initialProfile: null, initialRecords: []),
    );

    expect(find.text('建立你的量測基準'), findsOneWidget);
    expect(find.text('開始使用'), findsOneWidget);
  });
}
