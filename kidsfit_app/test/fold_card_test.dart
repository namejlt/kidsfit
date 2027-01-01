import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kidsfit/presentation/widgets/common.dart';

void main() {
  testWidgets('详情默认折叠，点开后展示完整说明，再点可收起', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: FoldCard(
              title: '护眼与户外小提示',
              icon: Icons.visibility_outlined,
              children: [Text('完整说明只在点开后出现')],
            ),
          ),
        ),
      ),
    );

    expect(find.text('护眼与户外小提示'), findsOneWidget);
    expect(find.text('完整说明只在点开后出现'), findsNothing);

    await tester.tap(find.text('护眼与户外小提示'));
    await tester.pumpAndSettle();
    expect(find.text('完整说明只在点开后出现'), findsOneWidget);

    await tester.tap(find.text('护眼与户外小提示'));
    await tester.pumpAndSettle();
    expect(find.text('完整说明只在点开后出现'), findsNothing);
  });
}
