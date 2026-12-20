import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:cityzens_app/core/theme/app_theme.dart';
import 'package:cityzens_app/core/theme/theme_provider.dart';
import 'package:cityzens_app/data/repositories/office_hours_repository.dart';
import 'package:cityzens_app/presentation/office_hours/office_hours_provider.dart';
import 'package:cityzens_app/presentation/office_hours/office_hours_view.dart';
import 'package:cityzens_app/presentation/office_hours/widgets/book_appointment_sheet.dart';

import '../helpers/test_database.dart';

void main() {
  group('OfficeHoursView Widget & Viewport Safety Tests', () {
    late OfficeHoursRepository repository;
    late OfficeHoursProvider provider;
    late ThemeProvider themeProvider;

    setUp(() async {
      final db = await createTestDatabase();
      repository = OfficeHoursRepository(database: db);
      provider = OfficeHoursProvider(repository: repository);
      themeProvider = ThemeProvider(null);
      await provider.loadData();
    });

    Widget buildTestApp({required Widget child, ThemeData? theme}) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<OfficeHoursProvider>.value(value: provider),
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ],
        child: MaterialApp(theme: theme ?? AppTheme.darkTheme(), home: child),
      );
    }

    testWidgets(
      'Renders OfficeHoursView with unique FAB heroTag fab_office_hours_book',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildTestApp(child: const OfficeHoursView()));
        await tester.pumpAndSettle();

        final fabFinder = find.byType(FloatingActionButton);
        expect(fabFinder, findsOneWidget);

        final fab = tester.widget<FloatingActionButton>(fabFinder);
        expect(fab.heroTag, equals('fab_office_hours_book'));
        expect(find.text('Faculty Office Hours Scheduler'), findsOneWidget);
        expect(find.text('15-MINUTE CONSULTATION SLOTS'), findsOneWidget);
      },
    );

    testWidgets(
      'BookAppointmentSheet validates empty agenda & topic tags then saves appointment',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildTestApp(child: const OfficeHoursView()));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        expect(find.byType(BookAppointmentSheet), findsOneWidget);

        // Submit empty form to trigger inline validation
        await tester.ensureVisible(find.text('Confirm Appointment'));
        await tester.tap(find.text('Confirm Appointment'));
        await tester.pumpAndSettle();
        expect(find.text('Consultation agenda is required.'), findsOneWidget);
        expect(
          find.text('Select at least one academic topic tag.'),
          findsOneWidget,
        );

        // Enter valid agenda, pick topic tag, and submit
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Consultation Agenda'),
          'Review distributed consensus midterm proof derivation.',
        );
        await tester.ensureVisible(find.text('Exam Review'));
        await tester.tap(find.text('Exam Review'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Confirm Appointment'));
        await tester.tap(find.text('Confirm Appointment'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BookAppointmentSheet), findsNothing);
        expect(provider.appointments.length, equals(2));
        expect(provider.auditLog.length, equals(2));
      },
    );

    testWidgets(
      'Switching to Appointments and Audit Trail tabs displays persisted SQLite history',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildTestApp(child: const OfficeHoursView()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Appointments'));
        await tester.pumpAndSettle();
        expect(find.text('OH-401-7A2C'), findsNothing);
        expect(find.textContaining('OH-401-7A2C'), findsOneWidget);

        await tester.tap(find.text('Audit Trail'));
        await tester.pumpAndSettle();
        expect(find.text('CREATED'), findsOneWidget);
        expect(
          find.textContaining('Initial 15-minute consultation reservation'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Renders 800x360 landscape viewport with ZERO RenderFlex overflows in Dark and Light modes',
      (tester) async {
        tester.view.physicalSize = const Size(800, 360);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildTestApp(
            child: const OfficeHoursView(),
            theme: AppTheme.darkTheme(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('FACULTY DIRECTORY'), findsOneWidget);
        expect(find.text('15-MINUTE CONSULTATION SLOTS'), findsOneWidget);

        await tester.pumpWidget(
          buildTestApp(
            child: const OfficeHoursView(),
            theme: AppTheme.lightTheme(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
