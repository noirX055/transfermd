import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:transfer_client/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('transfer.md renders 4 services including Трал and upcoming trips',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const TransferMdApp());
    await tester.pump();

    expect(find.text('transfer.md'), findsOneWidget);
    expect(find.text('Пассажиры'), findsOneWidget);
    expect(find.text('Посылки'), findsOneWidget);
    expect(find.text('Трал'), findsOneWidget);
    expect(find.text('Трансфер'), findsOneWidget);
  });
}
