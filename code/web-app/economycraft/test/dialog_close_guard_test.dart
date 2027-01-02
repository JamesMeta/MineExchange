// The market dialog frame imports package:web, so this only compiles for a
// browser:
// flutter test --platform chrome test/dialog_close_guard_test.dart
@TestOn('browser')
library;

import 'dart:async';

import 'package:economycraft/classes/modals/ai_type.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/bailout_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/tariff_editor_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/add_citizen_dialog.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the dialog under test closed with.
class _DialogOutcome {
  bool isClosed = false;
  Object? result;
}

Future<_DialogOutcome> _open(WidgetTester tester, Widget dialog) async {
  final outcome = _DialogOutcome();
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder:
            (context) => TextButton(
              onPressed: () async {
                outcome.result = await showDialog<Object?>(
                  context: context,
                  builder: (_) => dialog,
                );
                outcome.isClosed = true;
              },
              child: const Text('Open'),
            ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return outcome;
}

/// Lets a closing dialog finish. A running request shows an endless spinner,
/// so pumpAndSettle would time out.
Future<void> _pumpClose(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _tapOutside(WidgetTester tester) async {
  await tester.tapAt(const Offset(5, 5));
  await _pumpClose(tester);
}

Future<void> _pressEscape(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await _pumpClose(tester);
}

Future<void> _submit(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pump();
}

Future<void> _expectStaysOpen(
  WidgetTester tester,
  _DialogOutcome outcome,
) async {
  await _tapOutside(tester);
  expect(outcome.isClosed, isFalse, reason: 'closed by clicking outside');
  await _pressEscape(tester);
  expect(outcome.isClosed, isFalse, reason: 'closed by Esc');
}

/// Checks a dialog that stays open during its request, closes with
/// [successResult] when it succeeds, and can be closed again when it fails.
void _testCloseGuard<T>(
  String name, {
  required Widget Function(Future<T> Function() request) buildDialog,
  required String submitLabel,
  required T success,
  required T failure,
  required Object successResult,
  String? failureMessage,
  Future<void> Function(WidgetTester tester)? fillIn,
}) {
  group(name, () {
    testWidgets('stays open while running, then closes on success', (
      tester,
    ) async {
      final request = Completer<T>();
      final outcome = await _open(tester, buildDialog(() => request.future));
      await fillIn?.call(tester);
      await _submit(tester, submitLabel);
      await _expectStaysOpen(tester, outcome);

      request.complete(success);
      await tester.pumpAndSettle();
      expect(outcome.isClosed, isTrue);
      expect(outcome.result, successResult);
    });

    testWidgets('can be closed again after a failure', (tester) async {
      final request = Completer<T>();
      final outcome = await _open(tester, buildDialog(() => request.future));
      await fillIn?.call(tester);
      await _submit(tester, submitLabel);
      await _expectStaysOpen(tester, outcome);

      request.complete(failure);
      await tester.pumpAndSettle();
      expect(outcome.isClosed, isFalse);
      if (failureMessage != null) {
        expect(find.text(failureMessage), findsOneWidget);
      }

      await _pressEscape(tester);
      expect(outcome.isClosed, isTrue);
      expect(outcome.result, isNull);
    });
  });
}

/// The frame shared by the buy, sell and hut dialogs, closing on success the
/// way they do.
Widget _marketDialog(Future<bool> Function() request) {
  return Builder(
    builder:
        (context) => MarketDialogFrame(
          title: 'Oak Log',
          badgeLabel: 'For Sale',
          accentColor: Colors.blue,
          lightTintColor: Colors.white,
          darkAccentColor: Colors.indigo,
          bodyChildren: const [],
          actionLabel: 'Buy Item',
          actionIcon: Icons.shopping_cart_checkout,
          onCompleteAction: () async {
            final succeeded = await request();
            if (succeeded && context.mounted) Navigator.of(context).pop(true);
          },
        ),
  );
}

Widget _bailoutDialog({
  Future<bool> Function()? onBailOut,
  Future<bool> Function()? onAssumeLoan,
}) {
  return BailoutDialog(
    citizenName: 'Steve Miner',
    loan: Loan.fromMap({
      'id': 1,
      'principal': 100,
      'remaining_installments': 10,
      'missed_payments': 2,
    }),
    loadOwnerBalance: () async => 1000,
    onBailOut: (_) => onBailOut!(),
    onAssumeLoan: () => onAssumeLoan!(),
  );
}

Widget _addCitizenDialog({
  Future<bool?> Function()? checkName,
  required Future<Player?> Function() addCitizen,
}) {
  return AddCitizenDialog(
    loadJobs: () async => [AiType(id: 1, code: 1, name: 'Farmer')],
    isNameAvailable: (_) => checkName!(),
    onAddCitizen: (_, _) => addCitizen(),
  );
}

Future<void> _pickJob(WidgetTester tester) async {
  await tester.tap(find.byType(DropdownMenu<AiType>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Farmer').last);
  await tester.pumpAndSettle();
}

void main() {
  final citizen = Player.fromMap({'id': 7, 'minecraft_username': 'Farmer 1'});

  _testCloseGuard<bool>(
    'market purchase',
    buildDialog: _marketDialog,
    submitLabel: 'Buy Item',
    success: true,
    failure: false,
    successResult: true,
  );

  _testCloseGuard<bool>(
    'bailout',
    buildDialog: (request) => _bailoutDialog(onBailOut: request),
    submitLabel: 'Pay \$20.00',
    success: true,
    failure: false,
    successResult: BailoutResult.paid,
    failureMessage: 'The bailout could not be completed. Please try again.',
  );

  _testCloseGuard<bool>(
    'loan takeover',
    buildDialog: (request) => _bailoutDialog(onAssumeLoan: request),
    fillIn: (tester) async {
      await tester.ensureVisible(find.text('Take over the loan'));
      await tester.tap(find.text('Take over the loan'));
      await tester.pumpAndSettle();
    },
    submitLabel: 'Take over loan',
    success: true,
    failure: false,
    successResult: BailoutResult.assumed,
    failureMessage: 'The loan could not be taken over. Please try again.',
  );

  _testCloseGuard<bool>(
    'tariff',
    buildDialog:
        (request) => TariffEditorDialog(
          fixedTarget: (id: 2, name: 'Oakvale', avatarUrl: ''),
          loadColonies: () async => [],
          excludedColonyIds: const {},
          onSave: (_, _) => request(),
        ),
    submitLabel: 'Place tariff',
    success: true,
    failure: false,
    successResult: true,
    failureMessage: 'The tariff could not be saved. Please try again.',
  );

  _testCloseGuard<Player?>(
    'add citizen',
    buildDialog: (request) => _addCitizenDialog(addCitizen: request),
    fillIn: _pickJob,
    submitLabel: 'Add AI citizen',
    success: citizen,
    failure: null,
    successResult: citizen,
    failureMessage: 'Could not add the citizen. Please try again.',
  );

  testWidgets('add citizen stays open while the name is checked', (
    tester,
  ) async {
    final nameCheck = Completer<bool?>();
    final outcome = await _open(
      tester,
      _addCitizenDialog(
        checkName: () => nameCheck.future,
        addCitizen: () async => citizen,
      ),
    );
    await _pickJob(tester);
    await tester.enterText(find.byType(TextField).last, 'Steve Miner');
    await _submit(tester, 'Add AI citizen');
    await _expectStaysOpen(tester, outcome);

    nameCheck.complete(true);
    await tester.pumpAndSettle();
    expect(outcome.result, citizen);
  });
}
