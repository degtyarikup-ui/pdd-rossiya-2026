import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_exam_ui/pdd_exam_ui.dart';
import 'package:pdd_israel/israel_config.dart';

void main() {
  testWidgets('Israel app boots with RU default, disclaimer, and switches to HE RTL', (
    tester,
  ) async {
    await tester.pumpWidget(PddAppShell(config: israelConfig));
    await tester.pumpAndSettle();

    expect(find.textContaining('Теория ПДД Израиль'), findsOneWidget);
    expect(
      find.textContaining('https://data.gov.il/dataset/tqru'),
      findsOneWidget,
    );
    expect(find.text('Экзамен'), findsOneWidget);

    await tester.tap(find.text('עברית'));
    await tester.pumpAndSettle();
    expect(find.textContaining('תיאוריה ישראל'), findsOneWidget);
  });
}
