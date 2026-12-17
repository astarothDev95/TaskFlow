import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:taskflow/core/user_preferences.dart';
import 'package:taskflow/core/user_preferences_controller.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';

import 'support/test_app.dart';

class MockTaskApiService extends Mock implements TaskApiService {}

Future<UserPreferencesController> loadedController([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(values);
  final controller = UserPreferencesController(
    SharedPreferencesUserPreferences(SharedPreferencesAsync()),
  );
  await controller.load();
  return controller;
}

Future<void> pumpApp(
  WidgetTester tester,
  MockTaskApiService api,
  UserPreferencesController preferences,
) async {
  when(() => api.fetchTasks()).thenAnswer((_) async => []);
  await tester.pumpWidget(buildTestApp(api, preferences: preferences));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'settings route shows stored name and theme and saves new values',
    (WidgetTester tester) async {
      final api = MockTaskApiService();
      final preferences = await loadedController({
        'user_name': 'Ana',
        'theme_mode': 'dark',
      });

      await pumpApp(tester, api, preferences);

      expect(find.text('Hola, Ana'), findsOneWidget);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );

      await tester.tap(find.byTooltip('Configuración'));
      await tester.pumpAndSettle();

      expect(find.text('Configuración'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'Ana',
      );
      expect(find.text('Oscuro'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  Lucía  ');
      await tester.tap(find.byType(DropdownButtonFormField<ThemeMode>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Claro').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Nombre guardado'), findsOneWidget);
      expect(
        await SharedPreferencesUserPreferences(SharedPreferencesAsync())
            .readName(),
        'Lucía',
      );
      expect(
        await SharedPreferencesUserPreferences(SharedPreferencesAsync())
            .readThemeMode(),
        ThemeMode.light,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Hola, Lucía'), findsOneWidget);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );
    },
  );

  testWidgets(
    'settings keeps the saved name and shows no confirmation for blank input',
    (WidgetTester tester) async {
      final api = MockTaskApiService();
      final preferences = await loadedController({'user_name': 'Ana'});

      await pumpApp(tester, api, preferences);
      await tester.tap(find.byTooltip('Configuración'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Nombre guardado'), findsNothing);
      expect(preferences.name, 'Ana');
      expect(
        await SharedPreferencesUserPreferences(SharedPreferencesAsync())
            .readName(),
        'Ana',
      );
    },
  );

  testWidgets('saved name survives restarting the app', (
    WidgetTester tester,
  ) async {
    final api = MockTaskApiService();
    final preferences = await loadedController();

    await pumpApp(tester, api, preferences);
    expect(find.text('Hola, Estudiante'), findsOneWidget);

    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Lucía');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    final restarted = UserPreferencesController(
      SharedPreferencesUserPreferences(SharedPreferencesAsync()),
    );
    await restarted.load();
    await pumpApp(tester, api, restarted);

    expect(find.text('Hola, Lucía'), findsOneWidget);
  });
}
