import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../models/document_annotation.dart';
import '../models/research_document.dart';

class ResearchReaderRepository {
  final AppDatabase database;

  ResearchReaderRepository({required this.database});

  Database get _db => database.db;

  Future<List<ResearchDocumentModel>> getDocuments({String? docType}) async {
    String? whereClause;
    List<dynamic>? whereArgs;

    if (docType != null && docType != 'All') {
      whereClause = 'doc_type = ?';
      whereArgs = [docType];
    }

    final results = await _db.query(
      'research_documents',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'created_at ASC, course_code ASC',
    );
    return results.map(ResearchDocumentModel.fromMap).toList();
  }

  Future<ResearchDocumentModel?> getDocumentById(String id) async {
    final results = await _db.query(
      'research_documents',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return ResearchDocumentModel.fromMap(results.first);
  }

  Future<void> updateLastReadPage(String documentId, int pageNumber) async {
    await _db.update(
      'research_documents',
      {'last_read_page': pageNumber},
      where: 'id = ?',
      whereArgs: [documentId],
    );
  }

  Future<List<DocumentAnnotationModel>> getAnnotationsForDocument(
    String documentId,
  ) async {
    final results = await _db.query(
      'document_annotations',
      where: 'document_id = ?',
      whereArgs: [documentId],
      orderBy: 'page_number ASC, created_at DESC',
    );
    return results.map(DocumentAnnotationModel.fromMap).toList();
  }

  Future<List<DocumentAnnotationModel>> getAllAnnotations() async {
    final results = await _db.query(
      'document_annotations',
      orderBy: 'updated_at DESC',
    );
    return results.map(DocumentAnnotationModel.fromMap).toList();
  }

  Future<Map<String, int>> getAnnotationCountsByDocument() async {
    final rows = await _db.rawQuery(
      'SELECT document_id, COUNT(*) AS cnt FROM document_annotations GROUP BY document_id',
    );
    final map = <String, int>{};
    for (final row in rows) {
      final docId = row['document_id'] as String?;
      final count = (row['cnt'] as num?)?.toInt() ?? 0;
      if (docId != null) {
        map[docId] = count;
      }
    }
    return map;
  }

  Future<DocumentAnnotationModel> createAnnotation(
    DocumentAnnotationModel annotation,
  ) async {
    await _db.insert(
      'document_annotations',
      annotation.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return annotation;
  }

  Future<DocumentAnnotationModel> updateAnnotation(
    DocumentAnnotationModel annotation,
  ) async {
    await _db.update(
      'document_annotations',
      annotation.toMap(),
      where: 'id = ?',
      whereArgs: [annotation.id],
    );
    return annotation;
  }

  Future<void> deleteAnnotation(String annotationId) async {
    await _db.delete(
      'document_annotations',
      where: 'id = ?',
      whereArgs: [annotationId],
    );
  }

  Future<void> markAnnotationsExported(List<String> annotationIds) async {
    if (annotationIds.isEmpty) return;

    await _db.transaction((txn) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final id in annotationIds) {
        await txn.update(
          'document_annotations',
          {'is_exported_to_tutor': 1, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
  }
}
