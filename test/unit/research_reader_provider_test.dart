import 'package:flutter_test/flutter_test.dart';
import 'package:cityzens_app/data/repositories/attendance_repository.dart';
import 'package:cityzens_app/data/repositories/library_repository.dart';
import 'package:cityzens_app/data/repositories/research_reader_repository.dart';
import 'package:cityzens_app/presentation/ai_tutor/ai_tutor_provider.dart';
import 'package:cityzens_app/presentation/research_reader/research_reader_provider.dart';

import '../helpers/test_database.dart';

void main() {
  group('ResearchReaderProvider & Annotation Sync Tests', () {
    late ResearchReaderRepository repository;
    late ResearchReaderProvider readerProvider;
    late AiTutorProvider aiTutorProvider;

    setUp(() async {
      final db = await createTestDatabase();
      repository = ResearchReaderRepository(database: db);
      readerProvider = ResearchReaderProvider(repository: repository);
      aiTutorProvider = AiTutorProvider(
        attendanceRepository: AttendanceRepository(database: db),
        libraryRepository: LibraryRepository(database: db),
      );
    });

    test(
      'Loads seeded documents and initializes selected document annotations',
      () async {
        await readerProvider.loadData();

        expect(readerProvider.documents.length, equals(3));
        expect(readerProvider.selectedDocument, isNotNull);
        expect(readerProvider.currentPage, equals(1));
        expect(readerProvider.annotations.isNotEmpty, true);
      },
    );

    test(
      'Filters documents by docType and search query case-insensitively',
      () async {
        await readerProvider.loadData();

        readerProvider.setDocTypeFilter('Syllabus');
        expect(
          readerProvider.filteredDocuments.every(
            (d) => d.docType == 'Syllabus',
          ),
          true,
        );
        expect(readerProvider.filteredDocuments.isNotEmpty, true);

        readerProvider.setDocTypeFilter('All');
        readerProvider.setSearchQuery('impeller');
        expect(readerProvider.filteredDocuments.length, equals(1));
        expect(readerProvider.filteredDocuments.first.courseCode, 'CS-405');
      },
    );

    test('Navigating pages updates currentPage and persists lastReadPage in SQLite', () async {
      await readerProvider.loadData();
      final docId = readerProvider.selectedDocument!.id;

      await readerProvider.nextPage();
      expect(readerProvider.currentPage, equals(2));

      final persistedDoc = await repository.getDocumentById(docId);
      expect(persistedDoc?.lastReadPage, equals(2));

      await readerProvider.previousPage();
      expect(readerProvider.currentPage, equals(1));
    });

    test('Creates, updates, filters, and deletes highlights and sticky notes in SQLite', () async {
      await readerProvider.loadData();
      final initialCount = readerProvider.annotations.length;

      final created = await readerProvider.addAnnotation(
        pageNumber: 2,
        paragraphIndex: 0,
        excerptText: 'Time in Raft is divided into logical terms.',
        stickyNote: 'Term monotonicity guarantees stale leader rejection.',
        annotationType: 'both',
        colorToken: 'secondary',
      );

      expect(created, isNotNull);
      expect(readerProvider.annotations.length, equals(initialCount + 1));

      // Filter Highlights vs Sticky Notes
      readerProvider.setAnnotationFilter('Sticky Notes');
      expect(
        readerProvider.filteredAnnotations.any((a) => a.id == created!.id),
        true,
      );

      // Update existing note
      await readerProvider.updateAnnotation(
        created!,
        excerptText: created.excerptText,
        stickyNote: 'Updated Raft term invariant summary.',
        annotationType: 'sticky_note',
        colorToken: 'error',
      );

      final updated = readerProvider.annotations.firstWhere(
        (a) => a.id == created.id,
      );
      expect(
        updated.stickyNote,
        equals('Updated Raft term invariant summary.'),
      );
      expect(updated.colorToken, equals('error'));
      expect(updated.hasHighlight, false);

      // Delete annotation
      await readerProvider.deleteAnnotation(created.id);
      expect(readerProvider.annotations.any((a) => a.id == created.id), false);
    });

    test('Exports annotated reading notes directly to AiTutorProvider and marks SQLite synced', () async {
      await readerProvider.loadData();
      final doc = readerProvider.selectedDocument!;
      final annotations = readerProvider.annotations;
      expect(annotations.isNotEmpty, true);

      await aiTutorProvider.importAnnotatedNotes(
        document: doc,
        annotations: annotations,
        synthesisMode: 'Exam Key Takeaways',
      );
      await readerProvider.markExportedToTutor(
        annotations.map((a) => a.id).toList(),
      );

      expect(aiTutorProvider.isStreaming, false);
      expect(aiTutorProvider.messages.length, equals(3));
      expect(
        aiTutorProvider.messages[1].text,
        contains('Annotated Reading Notes Export'),
      );
      expect(aiTutorProvider.messages.last.text, contains(doc.courseCode));
      expect(
        readerProvider.annotations.every((a) => a.isExportedToTutor),
        true,
      );
    });

    test(
      'buildMarkdownExport formats course metadata, excerpts, and sticky notes',
      () async {
        await readerProvider.loadData();
        final md = readerProvider.buildMarkdownExport(
          readerProvider.annotations,
        );

        expect(md, contains('# ${readerProvider.selectedDocument!.title}'));
        expect(md, contains('## Annotated Highlights & Sticky Notes'));
        expect(md, contains('Note:'));
      },
    );
  });
}
