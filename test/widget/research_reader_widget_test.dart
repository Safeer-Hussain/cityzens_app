import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:cityzens_app/core/theme/app_theme.dart';
import 'package:cityzens_app/core/theme/theme_provider.dart';
import 'package:cityzens_app/data/repositories/attendance_repository.dart';
import 'package:cityzens_app/data/repositories/library_repository.dart';
import 'package:cityzens_app/data/repositories/research_reader_repository.dart';
import 'package:cityzens_app/presentation/ai_tutor/ai_academic_tutor_view.dart';
import 'package:cityzens_app/presentation/ai_tutor/ai_tutor_provider.dart';
import 'package:cityzens_app/presentation/research_reader/research_reader_provider.dart';
import 'package:cityzens_app/presentation/research_reader/research_reader_view.dart';
import 'package:cityzens_app/presentation/research_reader/widgets/annotation_editor_sheet.dart';
import 'package:cityzens_app/presentation/research_reader/widgets/export_notes_sheet.dart';

import '../helpers/test_database.dart';

void main() {
  group('ResearchReaderView Widget & Viewport Safety Tests', () {
    late ResearchReaderRepository repository;
    late ResearchReaderProvider readerProvider;
    late AiTutorProvider aiTutorProvider;
    late ThemeProvider themeProvider;

    setUp(() async {
      final db = await createTestDatabase();
      repository = ResearchReaderRepository(database: db);
      readerProvider = ResearchReaderProvider(repository: repository);
      aiTutorProvider = AiTutorProvider(
        attendanceRepository: AttendanceRepository(database: db),
        libraryRepository: LibraryRepository(database: db),
      );
      themeProvider = ThemeProvider(null);
      await readerProvider.loadData();
    });

    Widget buildTestApp({required Widget child, ThemeData? theme}) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<ResearchReaderProvider>.value(
            value: readerProvider,
          ),
          ChangeNotifierProvider<AiTutorProvider>.value(value: aiTutorProvider),
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ],
        child: MaterialApp(theme: theme ?? AppTheme.darkTheme(), home: child),
      );
    }

    testWidgets(
      'Renders ResearchReaderView with unique FAB heroTag fab_pdf_annotate',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildTestApp(child: const ResearchReaderView()),
        );
        await tester.pumpAndSettle();

        final fabFinder = find.byType(FloatingActionButton);
        expect(fabFinder, findsOneWidget);

        final fab = tester.widget<FloatingActionButton>(fabFinder);
        expect(fab.heroTag, equals('fab_pdf_annotate'));
        expect(find.text('Research Paper PDF Reader'), findsOneWidget);
        expect(find.text('Page 1 / 3'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping FAB opens AnnotationEditorSheet, validates empty form, and saves note',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildTestApp(child: const ResearchReaderView()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        expect(find.byType(AnnotationEditorSheet), findsOneWidget);

        // Trigger validation error with empty note
        await tester.ensureVisible(find.text('Save Highlight & Note'));
        await tester.tap(find.text('Save Highlight & Note'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Sticky note text is required'),
          findsOneWidget,
        );

        // Enter note and submit
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Sticky Note Commentary'),
          'Check Paxos equivalence proof before quiz.',
        );
        await tester.ensureVisible(find.text('Save Highlight & Note'));
        await tester.tap(find.text('Save Highlight & Note'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AnnotationEditorSheet), findsNothing);
        expect(
          find.textContaining('Check Paxos equivalence proof before quiz.'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'Renders 800x360 landscape viewport with ZERO RenderFlex overflows in Dark and Light themes',
      (tester) async {
        tester.view.physicalSize = const Size(800, 360);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildTestApp(
            child: const ResearchReaderView(),
            theme: AppTheme.darkTheme(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('INDEXED SYLLABI & PAPERS'), findsOneWidget);

        await tester.pumpWidget(
          buildTestApp(
            child: const ResearchReaderView(),
            theme: AppTheme.lightTheme(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tapping Export to AI Tutor opens ExportNotesSheet and exports notes',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildTestApp(child: const ResearchReaderView()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Export Notes to AI Tutor'));
        await tester.pumpAndSettle();

        expect(find.byType(ExportNotesSheet), findsOneWidget);
        expect(find.text('Export Notes to AI Tutor'), findsOneWidget);

        await tester.ensureVisible(find.text('Send to AI Tutor'));
        await tester.tap(find.text('Send to AI Tutor'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AiAcademicTutorView), findsOneWidget);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1200)),
        );
        await tester.pumpAndSettle();
        expect(aiTutorProvider.isStreaming, false);
        expect(aiTutorProvider.messages.length, equals(3));
      },
    );
  });
}
