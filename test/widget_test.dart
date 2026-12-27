import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habit/providers/habit_provider.dart';
import 'package:habit/screens/profile_screen.dart';
import 'package:habit/widgets/add_habit_modal.dart';
import 'package:habit/widgets/diary_modal.dart';
import 'package:habit/widgets/mood_picker.dart';

void main() {
  testWidgets('Screens and MoodPicker render without layout errors', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});
    final provider = HabitProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);

    // Tap mood bubble on ProfileScreen
    await tester.tap(find.text('Set mood'));
    await tester.pumpAndSettle();
    expect(find.byType(MoodPicker), findsOneWidget);

    // Tap Custom button to open Add Custom Mood dialog
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('Add Custom Mood'), findsOneWidget);

    // Close dialog & sheet
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Test DiaryModal
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: DiaryModal(
              date: DateTime.now(),
              initialEntry: '',
              onSave: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DiaryModal), findsOneWidget);

    // Test AddHabitModal
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: Scaffold(body: AddHabitModal()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AddHabitModal), findsOneWidget);
  });
}
