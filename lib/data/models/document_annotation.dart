class DocumentAnnotationModel {
  final String id;
  final String documentId;
  final int pageNumber;
  final int paragraphIndex;
  final String excerptText;
  final String stickyNote;
  final String annotationType; // 'highlight', 'sticky_note', 'both'
  final String colorToken; // 'primary', 'secondary', 'tertiary', 'error'
  final bool isExportedToTutor;
  final int createdAt;
  final int updatedAt;

  const DocumentAnnotationModel({
    required this.id,
    required this.documentId,
    required this.pageNumber,
    required this.paragraphIndex,
    required this.excerptText,
    required this.stickyNote,
    required this.annotationType,
    this.colorToken = 'primary',
    this.isExportedToTutor = false,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get hasHighlight =>
      annotationType == 'highlight' || annotationType == 'both';

  bool get hasStickyNote =>
      stickyNote.trim().isNotEmpty &&
      (annotationType == 'sticky_note' || annotationType == 'both');

  DocumentAnnotationModel copyWith({
    String? id,
    String? documentId,
    int? pageNumber,
    int? paragraphIndex,
    String? excerptText,
    String? stickyNote,
    String? annotationType,
    String? colorToken,
    bool? isExportedToTutor,
    int? createdAt,
    int? updatedAt,
  }) {
    return DocumentAnnotationModel(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      pageNumber: pageNumber ?? this.pageNumber,
      paragraphIndex: paragraphIndex ?? this.paragraphIndex,
      excerptText: excerptText ?? this.excerptText,
      stickyNote: stickyNote ?? this.stickyNote,
      annotationType: annotationType ?? this.annotationType,
      colorToken: colorToken ?? this.colorToken,
      isExportedToTutor: isExportedToTutor ?? this.isExportedToTutor,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'document_id': documentId,
      'page_number': pageNumber,
      'paragraph_index': paragraphIndex,
      'excerpt_text': excerptText,
      'sticky_note': stickyNote,
      'annotation_type': annotationType,
      'color_token': colorToken,
      'is_exported_to_tutor': isExportedToTutor ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory DocumentAnnotationModel.fromMap(Map<String, dynamic> map) {
    return DocumentAnnotationModel(
      id: map['id'] as String,
      documentId: map['document_id'] as String,
      pageNumber: (map['page_number'] as num?)?.toInt() ?? 1,
      paragraphIndex: (map['paragraph_index'] as num?)?.toInt() ?? -1,
      excerptText: (map['excerpt_text'] as String?) ?? '',
      stickyNote: (map['sticky_note'] as String?) ?? '',
      annotationType: (map['annotation_type'] as String?) ?? 'both',
      colorToken: (map['color_token'] as String?) ?? 'primary',
      isExportedToTutor: (map['is_exported_to_tutor'] as num?)?.toInt() == 1,
      createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
      updatedAt: (map['updated_at'] as num?)?.toInt() ?? 0,
    );
  }
}
