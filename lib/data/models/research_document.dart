import 'dart:convert';

class DocumentPageModel {
  final int pageNumber;
  final String heading;
  final List<String> paragraphs;

  const DocumentPageModel({
    required this.pageNumber,
    required this.heading,
    required this.paragraphs,
  });

  Map<String, dynamic> toMap() {
    return {
      'page_number': pageNumber,
      'heading': heading,
      'paragraphs': paragraphs,
    };
  }

  factory DocumentPageModel.fromMap(Map<String, dynamic> map) {
    final rawParagraphs = map['paragraphs'];
    List<String> parsedParagraphs = [];
    if (rawParagraphs is List) {
      parsedParagraphs = rawParagraphs.map((e) => e.toString()).toList();
    }

    return DocumentPageModel(
      pageNumber: (map['page_number'] as num?)?.toInt() ?? 1,
      heading: (map['heading'] as String?) ?? '',
      paragraphs: parsedParagraphs,
    );
  }
}

class ResearchDocumentModel {
  final String id;
  final String courseCode;
  final String title;
  final String authors;
  final String docType;
  final String fileName;
  final String fileSizeLabel;
  final int publishedYear;
  final int pageCount;
  final int lastReadPage;
  final List<DocumentPageModel> pages;
  final int createdAt;

  const ResearchDocumentModel({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.authors,
    required this.docType,
    required this.fileName,
    required this.fileSizeLabel,
    required this.publishedYear,
    required this.pageCount,
    required this.lastReadPage,
    required this.pages,
    required this.createdAt,
  });

  DocumentPageModel? pageAt(int pageNumber) {
    for (final page in pages) {
      if (page.pageNumber == pageNumber) return page;
    }
    return pages.isNotEmpty ? pages.first : null;
  }

  ResearchDocumentModel copyWith({
    String? id,
    String? courseCode,
    String? title,
    String? authors,
    String? docType,
    String? fileName,
    String? fileSizeLabel,
    int? publishedYear,
    int? pageCount,
    int? lastReadPage,
    List<DocumentPageModel>? pages,
    int? createdAt,
  }) {
    return ResearchDocumentModel(
      id: id ?? this.id,
      courseCode: courseCode ?? this.courseCode,
      title: title ?? this.title,
      authors: authors ?? this.authors,
      docType: docType ?? this.docType,
      fileName: fileName ?? this.fileName,
      fileSizeLabel: fileSizeLabel ?? this.fileSizeLabel,
      publishedYear: publishedYear ?? this.publishedYear,
      pageCount: pageCount ?? this.pageCount,
      lastReadPage: lastReadPage ?? this.lastReadPage,
      pages: pages ?? this.pages,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'course_code': courseCode,
      'title': title,
      'authors': authors,
      'doc_type': docType,
      'file_name': fileName,
      'file_size_label': fileSizeLabel,
      'published_year': publishedYear,
      'page_count': pageCount,
      'last_read_page': lastReadPage,
      'pages_json': jsonEncode(pages.map((p) => p.toMap()).toList()),
      'created_at': createdAt,
    };
  }

  factory ResearchDocumentModel.fromMap(Map<String, dynamic> map) {
    List<DocumentPageModel> parsedPages = [];
    final rawJson = map['pages_json'];
    if (rawJson is String && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is List) {
          parsedPages = decoded
              .whereType<Map<String, dynamic>>()
              .map(DocumentPageModel.fromMap)
              .toList();
        }
      } catch (_) {
        parsedPages = [];
      }
    }

    return ResearchDocumentModel(
      id: map['id'] as String,
      courseCode: map['course_code'] as String,
      title: map['title'] as String,
      authors: map['authors'] as String,
      docType: (map['doc_type'] as String?) ?? 'Research Paper',
      fileName: (map['file_name'] as String?) ?? 'document.pdf',
      fileSizeLabel: (map['file_size_label'] as String?) ?? '1.2 MB',
      publishedYear: (map['published_year'] as num?)?.toInt() ?? 2026,
      pageCount: (map['page_count'] as num?)?.toInt() ?? parsedPages.length,
      lastReadPage: (map['last_read_page'] as num?)?.toInt() ?? 1,
      pages: parsedPages,
      createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
    );
  }
}
