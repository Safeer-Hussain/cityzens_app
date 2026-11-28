import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../data/models/document_annotation.dart';
import '../../data/models/research_document.dart';
import '../../data/repositories/research_reader_repository.dart';

class ResearchReaderProvider extends ChangeNotifier {
  final ResearchReaderRepository repository;

  static const List<String> docTypeFilters = [
    'All',
    'Syllabus',
    'Lecture Notes',
    'Research Paper',
  ];

  static const List<String> annotationFilters = [
    'All',
    'Highlights',
    'Sticky Notes',
  ];

  static const List<String> colorTokens = [
    'primary',
    'secondary',
    'tertiary',
    'error',
  ];

  bool _isLoading = false;
  String? _errorMessage;

  List<ResearchDocumentModel> _documents = [];
  ResearchDocumentModel? _selectedDocument;
  List<DocumentAnnotationModel> _annotations = [];
  Map<String, int> _annotationCounts = {};

  int _currentPage = 1;
  double _zoomScale = 1.0;
  String _docTypeFilter = 'All';
  String _annotationFilter = 'All';
  String _searchQuery = '';

  ResearchReaderProvider({required this.repository});

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<ResearchDocumentModel> get documents => List.unmodifiable(_documents);
  ResearchDocumentModel? get selectedDocument => _selectedDocument;
  List<DocumentAnnotationModel> get annotations =>
      List.unmodifiable(_annotations);
  int get currentPage => _currentPage;
  double get zoomScale => _zoomScale;
  String get docTypeFilter => _docTypeFilter;
  String get annotationFilter => _annotationFilter;
  String get searchQuery => _searchQuery;

  int annotationCountForDocument(String documentId) =>
      _annotationCounts[documentId] ?? 0;

  DocumentPageModel? get currentPageModel =>
      _selectedDocument?.pageAt(_currentPage);

  List<ResearchDocumentModel> get filteredDocuments {
    return _documents.where((doc) {
      if (_docTypeFilter != 'All' && doc.docType != _docTypeFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final matchesTitle = doc.title.toLowerCase().contains(q);
        final matchesCode = doc.courseCode.toLowerCase().contains(q);
        final matchesAuthor = doc.authors.toLowerCase().contains(q);
        final matchesFile = doc.fileName.toLowerCase().contains(q);
        if (!matchesTitle && !matchesCode && !matchesAuthor && !matchesFile) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  List<DocumentAnnotationModel> get currentPageAnnotations {
    return _annotations.where((ann) => ann.pageNumber == _currentPage).toList();
  }

  List<DocumentAnnotationModel> get filteredAnnotations {
    return _annotations.where((ann) {
      if (_annotationFilter == 'Highlights') {
        return ann.hasHighlight;
      }
      if (_annotationFilter == 'Sticky Notes') {
        return ann.hasStickyNote;
      }
      return true;
    }).toList();
  }

  DocumentAnnotationModel? annotationForParagraph(
    int pageNumber,
    int paragraphIndex,
  ) {
    for (final ann in _annotations) {
      if (ann.pageNumber == pageNumber &&
          ann.paragraphIndex == paragraphIndex) {
        return ann;
      }
    }
    return null;
  }

  Future<void> loadData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _documents = await repository.getDocuments();
      _annotationCounts = await repository.getAnnotationCountsByDocument();

      if (_documents.isNotEmpty) {
        final currentId = _selectedDocument?.id;
        final targetDoc = currentId != null
            ? _documents.firstWhere(
                (d) => d.id == currentId,
                orElse: () => _documents.first,
              )
            : _documents.first;
        _selectedDocument = targetDoc;
        _currentPage = targetDoc.lastReadPage.clamp(
          1,
          max(1, targetDoc.pageCount),
        );
        _annotations = await repository.getAnnotationsForDocument(targetDoc.id);
      } else {
        _selectedDocument = null;
        _annotations = [];
        _currentPage = 1;
      }
    } catch (e) {
      _errorMessage = 'Failed to load research documents: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectDocument(ResearchDocumentModel doc) async {
    _selectedDocument = doc;
    _currentPage = doc.lastReadPage.clamp(1, max(1, doc.pageCount));
    _annotations = await repository.getAnnotationsForDocument(doc.id);
    notifyListeners();
  }

  Future<void> setPage(int page) async {
    final doc = _selectedDocument;
    if (doc == null) return;

    final int clamped = page.clamp(1, max(1, doc.pageCount)).toInt();
    if (clamped == _currentPage) return;

    _currentPage = clamped;
    final updatedDoc = doc.copyWith(lastReadPage: clamped);
    _selectedDocument = updatedDoc;
    final idx = _documents.indexWhere((d) => d.id == doc.id);
    if (idx != -1) {
      _documents[idx] = updatedDoc;
    }
    notifyListeners();

    await repository.updateLastReadPage(doc.id, clamped);
  }

  Future<void> nextPage() async {
    final doc = _selectedDocument;
    if (doc == null || _currentPage >= doc.pageCount) return;
    await setPage(_currentPage + 1);
  }

  Future<void> previousPage() async {
    if (_currentPage <= 1) return;
    await setPage(_currentPage - 1);
  }

  void setZoomScale(double scale) {
    final clamped = double.parse(scale.clamp(0.85, 1.40).toStringAsFixed(2));
    if (_zoomScale == clamped) return;
    _zoomScale = clamped;
    notifyListeners();
  }

  void setDocTypeFilter(String filter) {
    if (_docTypeFilter == filter) return;
    _docTypeFilter = filter;
    notifyListeners();
  }

  void setAnnotationFilter(String filter) {
    if (_annotationFilter == filter) return;
    _annotationFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<DocumentAnnotationModel?> addAnnotation({
    required int pageNumber,
    required int paragraphIndex,
    required String excerptText,
    required String stickyNote,
    required String annotationType,
    String colorToken = 'primary',
  }) async {
    final doc = _selectedDocument;
    if (doc == null) return null;

    final cleanExcerpt = excerptText.trim();
    final cleanNote = stickyNote.trim();
    if (cleanExcerpt.isEmpty && cleanNote.isEmpty) {
      _errorMessage = 'Enter a highlighted excerpt or sticky note text.';
      notifyListeners();
      return null;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final created = DocumentAnnotationModel(
      id: 'ann_${now}_${Random().nextInt(9999)}',
      documentId: doc.id,
      pageNumber: pageNumber,
      paragraphIndex: paragraphIndex,
      excerptText: cleanExcerpt.isNotEmpty
          ? cleanExcerpt
          : 'Page $pageNumber Reading Note',
      stickyNote: cleanNote,
      annotationType: annotationType,
      colorToken: colorToken,
      isExportedToTutor: false,
      createdAt: now,
      updatedAt: now,
    );

    await repository.createAnnotation(created);
    _annotations = await repository.getAnnotationsForDocument(doc.id);
    _annotationCounts = await repository.getAnnotationCountsByDocument();
    _errorMessage = null;
    notifyListeners();
    return created;
  }

  Future<void> updateAnnotation(
    DocumentAnnotationModel existing, {
    required String excerptText,
    required String stickyNote,
    required String annotationType,
    required String colorToken,
  }) async {
    final doc = _selectedDocument;
    if (doc == null) return;

    final updated = existing.copyWith(
      excerptText: excerptText.trim(),
      stickyNote: stickyNote.trim(),
      annotationType: annotationType,
      colorToken: colorToken,
      isExportedToTutor: false,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );

    await repository.updateAnnotation(updated);
    _annotations = await repository.getAnnotationsForDocument(doc.id);
    notifyListeners();
  }

  Future<void> deleteAnnotation(String annotationId) async {
    final doc = _selectedDocument;
    if (doc == null) return;

    await repository.deleteAnnotation(annotationId);
    _annotations = await repository.getAnnotationsForDocument(doc.id);
    _annotationCounts = await repository.getAnnotationCountsByDocument();
    notifyListeners();
  }

  Future<void> markExportedToTutor(List<String> annotationIds) async {
    final doc = _selectedDocument;
    if (doc == null || annotationIds.isEmpty) return;

    await repository.markAnnotationsExported(annotationIds);
    _annotations = await repository.getAnnotationsForDocument(doc.id);
    notifyListeners();
  }

  String buildMarkdownExport(List<DocumentAnnotationModel> selected) {
    final doc = _selectedDocument;
    if (doc == null) return '';

    final buffer = StringBuffer();
    buffer.writeln('# ${doc.title}');
    buffer.writeln(
      'Course: ${doc.courseCode} | Type: ${doc.docType} | File: ${doc.fileName}',
    );
    buffer.writeln('Authors: ${doc.authors} (${doc.publishedYear})');
    buffer.writeln('');
    buffer.writeln(
      '## Annotated Highlights & Sticky Notes (${selected.length})',
    );
    buffer.writeln('');

    for (final ann in selected) {
      buffer.writeln(
        '### Page ${ann.pageNumber} [${ann.annotationType.toUpperCase()}]',
      );
      if (ann.excerptText.isNotEmpty) {
        buffer.writeln('> ${ann.excerptText}');
      }
      if (ann.stickyNote.isNotEmpty) {
        buffer.writeln('Note: ${ann.stickyNote}');
      }
      buffer.writeln('');
    }

    return buffer.toString().trim();
  }
}
