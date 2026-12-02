import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:transfer_client/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('transfer.md L3 login validation and navigation to Home with 4 services',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const TransferMdApp());
    await tester.pumpAndSettle();

    // Стартовый экран — аутентификация вне shell-а
    expect(find.text('Вход в аккаунт'), findsOneWidget);

    // Попытка пустого входа вызывает ошибки валидации
    await tester.tap(find.text('Войти'));
    await tester.pump();
    expect(find.text('Введите e-mail'), findsOneWidget);

    // Валидный вход уводит на Главную через context.go('/')
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'artiom.vozian@isa.utm.md',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'parola123');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(find.text('Пассажиры'), findsWidgets);
    expect(find.text('Посылки'), findsWidgets);
    expect(find.text('Трал'), findsWidgets);
    expect(find.text('Трансфер'), findsWidgets);
  });
}
