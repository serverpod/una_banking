import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:una/una.dart';
import 'package:una_banking/data.dart';
import 'package:una_banking/screens/transactions_screen.dart';
import 'package:una_banking/widgets/flows.dart';

import 'support.dart';

/// A phone with its keyboard up: 390 x 844, as una's keyboard guide asks.
const keyboardPhone = Size(390, 844);

/// Types in every text field on the screen with the keyboard up, and
/// expects each one to end above it and the screen not to overflow.
///
/// Copied from una's keyboard guide
/// (`skills/una-overview/guides/keyboard.md`).
Future<void> expectFieldsClearTheKeyboard(
  WidgetTester tester, {
  double keyboard = 336,
}) async {
  final view = tester.view;
  final ratio = view.devicePixelRatio;
  final keyboardTop = view.physicalSize.height / ratio - keyboard;
  addTearDown(view.resetViewInsets);

  final fields = find.byType(EditableText);
  final count = fields.evaluate().length;
  expect(count, greaterThan(0), reason: 'no text field on this screen');
  for (var i = 0; i < count; i++) {
    final field = fields.at(i);
    await tester.ensureVisible(field);
    await tester.pump();
    await tester.showKeyboard(field);
    view.viewInsets = FakeViewPadding(bottom: keyboard * ratio);
    for (var frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      tester.takeException(),
      isNull,
      reason: 'the screen overflowed with field $i focused',
    );
    expect(
      tester.getRect(field).bottom,
      lessThanOrEqualTo(keyboardTop),
      reason: 'field $i is behind the keyboard',
    );
    view.resetViewInsets();
    await tester.pump();
  }
}

/// Every page and flow with a text field, on a phone with the keyboard
/// up: each field ends above the keys and nothing overflows. On a phone a
/// flow is a sheet.
void main() {
  setUpAll(setUpFonts);

  Future<void> pumpPhone(WidgetTester tester) =>
      pumpApp(tester, size: keyboardPhone);

  /// Opens a flow and waits out its sheet.
  Future<void> open(
    WidgetTester tester,
    void Function(BuildContext) flow,
  ) async {
    await pumpPhone(tester);
    flow(appContext(tester));
    await settle(tester, frames: 20);
    expect(find.byType(UnaSheet), findsOneWidget);
  }

  testWidgets('the statement\'s search clears the keyboard', (tester) async {
    await pumpPhone(tester);
    await push(tester, (context) => const TransactionsScreen());
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Send: the search for a person clears the keyboard', (
    tester,
  ) async {
    await open(tester, showSendFlow);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Send: the note clears the keyboard', (tester) async {
    await open(tester, (context) => showSendFlow(context, to: People.mei));
    expect(find.text('Add a note (optional)'), findsOneWidget);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Request: the note clears the keyboard', (tester) async {
    await open(tester, showRequestFlow);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Exchange: the amount clears the keyboard', (tester) async {
    await open(tester, showExchangeFlow);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('New card: the name clears the keyboard', (tester) async {
    await open(tester, showOrderCardFlow);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Change PIN: the digits clear the keyboard', (tester) async {
    await open(
      tester,
      (context) => showChangePinFlow(context, sessionOf(tester).cards.first),
    );
    await expectFieldsClearTheKeyboard(tester);
  });
}
