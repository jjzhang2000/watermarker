import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_watermarker/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: PhotoWatermarkerApp()));

    expect(find.text('Photo Watermarker'), findsOneWidget);
    expect(find.text('选择照片开始添加水印'), findsOneWidget);
  });
}
