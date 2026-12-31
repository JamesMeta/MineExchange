import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/screens/colony_management/colony_section.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_section_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The test font is much wider than the app's, so the longest labels don't
/// fit the side nav. An overflow fails the test.
void main() {
  for (final axis in Axis.values) {
    testWidgets('labels wider than the ${axis.name} nav do not overflow', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 220,
                child: ColonySectionNav(
                  colony: Company.fromMap({'id': 1, 'name': 'Oakvale'}),
                  selectedSection: ColonySection.overview,
                  onSectionSelected: (_) {},
                  axis: axis,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text(ColonySection.marketing.label), findsOneWidget);
    });
  }
}
