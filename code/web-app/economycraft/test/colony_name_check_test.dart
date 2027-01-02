// The snackbars import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/colony_name_check_test.dart
@TestOn('browser')
library;

import 'package:economycraft/classes/colony_rename_result.dart';
import 'package:economycraft/classes/modals/ai_type.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/picture_upload_result.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/add_citizen_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/colony_identity_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const renameMessages = {
    ColonyRenameResult.renamed: 'Colony renamed to Birchvale.',
    ColonyRenameResult.nameTaken: 'The name Birchvale is already taken.',
    ColonyRenameResult.failed: 'Could not rename the colony. Please try again.',
  };

  for (final MapEntry(key: result, value: message) in renameMessages.entries) {
    testWidgets('renaming a colony: ${result.name}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ColonyIdentityCard(
                colony: Company.fromMap({'id': 1, 'name': 'Oakvale'}),
                onRename: (_) async => result,
                onChangeAvatar:
                    () async => const PictureUploadResult.cancelled(),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Birchvale');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
    });
  }

  const nameErrors = {
    false: 'That name is already taken.',
    null: 'Could not check that name. Please try again.',
  };

  for (final MapEntry(key: isAvailable, value: message) in nameErrors.entries) {
    testWidgets('citizen name available: $isAvailable', (tester) async {
      var added = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AddCitizenDialog(
              loadJobs:
                  () async => [
                    AiType.fromMap({'id': 1, 'ai_type_name': 'Farmer'}),
                  ],
              isNameAvailable: (_) async => isAvailable,
              onAddCitizen: (_, __) async {
                added = true;
                return null;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownMenu<AiType>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Farmer').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Steve Miner');
      await tester.tap(find.widgetWithText(FilledButton, 'Add AI citizen'));
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(added, isFalse);
    });
  }
}
