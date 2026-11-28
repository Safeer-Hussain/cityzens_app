import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../data/models/document_annotation.dart';
import '../../../data/models/research_document.dart';
import 'research_reader_provider.dart';
import 'widgets/annotation_color_helper.dart';
import 'widgets/annotation_editor_sheet.dart';
import 'widgets/document_catalog_sheet.dart';
import 'widgets/export_notes_sheet.dart';

class ResearchReaderView extends StatefulWidget {
  const ResearchReaderView({super.key});

  @override
  State<ResearchReaderView> createState() => _ResearchReaderViewState();
}

class _ResearchReaderViewState extends State<ResearchReaderView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _masterScrollController = ScrollController();
  final ScrollController _detailScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ResearchReaderProvider>().loadData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _masterScrollController.dispose();
    _detailScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        toolbarHeight: isLandscape ? 36 : 56,
        backgroundColor: colors.surface,
        elevation: 0,
        title: Text(
          'Research Paper PDF Reader',
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.w800,
            fontSize: isLandscape ? 14 : 17,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Document Library Catalog',
            onPressed: () => _openDocumentCatalog(context, colors),
            icon: const Icon(Icons.library_books_outlined, size: 20),
          ),
          IconButton(
            tooltip: 'Export Notes to AI Tutor',
            onPressed: () => _openExportSheet(context, colors),
            icon: const Icon(Icons.psychology_alt_rounded, size: 20),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_pdf_annotate',
        onPressed: () {
          final provider = context.read<ResearchReaderProvider>();
          if (provider.selectedDocument == null) return;
          _openAnnotationEditor(
            context,
            colors: colors,
            pageNumber: provider.currentPage,
            paragraphIndex: -1,
            initialExcerpt: '',
          );
        },
        icon: const Icon(Icons.sticky_note_2_outlined, size: 18),
        label: const Text(
          'Add Note',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
      body: Consumer<ResearchReaderProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.documents.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.selectedDocument == null) {
            return Center(
              child: Text(
                'No research papers indexed.',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            );
          }

          if (isLandscape) {
            return _buildLandscapeLayout(context, provider, colors);
          }
          return _buildPortraitLayout(context, provider, colors);
        },
      ),
    );
  }

  Widget _buildPortraitLayout(
    BuildContext context,
    ResearchReaderProvider provider,
    ColorScheme colors,
  ) {
    final doc = provider.selectedDocument!;

    return RefreshIndicator(
      onRefresh: provider.loadData,
      child: SingleChildScrollView(
        controller: _masterScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildActiveDocumentBanner(context, doc, provider, colors),
            const SizedBox(height: 10),
            _buildReaderToolbar(provider, doc, colors),
            const SizedBox(height: 10),
            _buildEmbeddedPdfPage(context, provider, doc, colors),
            const SizedBox(height: 14),
            _buildAnnotationsLedgerHeader(context, provider, colors),
            const SizedBox(height: 8),
            _buildAnnotationsLedgerList(context, provider, colors),
            const SizedBox(height: 84),
          ],
        ),
      ),
    );
  }

  Widget _buildLandscapeLayout(
    BuildContext context,
    ResearchReaderProvider provider,
    ColorScheme colors,
  ) {
    final doc = provider.selectedDocument!;

    return Row(
      children: [
        // Left Master Pane: Catalog Switcher & Annotations Ledger
        Expanded(
          flex: 4,
          child: SingleChildScrollView(
            controller: _masterScrollController,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCompactLandscapeSearchAndChips(provider, colors),
                const SizedBox(height: 8),
                _buildSectionHeader('INDEXED SYLLABI & PAPERS', colors),
                const SizedBox(height: 6),
                _buildCompactDocumentStrip(provider, colors),
                const SizedBox(height: 10),
                _buildAnnotationsLedgerHeader(context, provider, colors),
                const SizedBox(height: 6),
                _buildAnnotationsLedgerList(context, provider, colors),
                const SizedBox(height: 64),
              ],
            ),
          ),
        ),
        VerticalDivider(width: 1, color: colors.outlineVariant),

        // Right Detail Pane: Embedded PDF Canvas & Interactive Paragraph Highlights
        Expanded(
          flex: 6,
          child: SingleChildScrollView(
            controller: _detailScrollController,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildReaderToolbar(provider, doc, colors),
                const SizedBox(height: 8),
                _buildEmbeddedPdfPage(context, provider, doc, colors),
                const SizedBox(height: 72),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveDocumentBanner(
    BuildContext context,
    ResearchDocumentModel doc,
    ResearchReaderProvider provider,
    ColorScheme colors,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.picture_as_pdf_rounded,
                    color: colors.primary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${doc.courseCode} • ${doc.docType.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onSecondaryContainer,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        doc.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${doc.authors} | ${doc.fileName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => _openDocumentCatalog(context, colors),
            icon: const Icon(Icons.swap_horiz_rounded, size: 15),
            label: const Text('Switch', style: TextStyle(fontSize: 11)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactLandscapeSearchAndChips(
    ResearchReaderProvider provider,
    ColorScheme colors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          onChanged: provider.setSearchQuery,
          decoration: InputDecoration(
            hintText: 'Filter syllabi or papers...',
            hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
            prefixIcon: const Icon(Icons.search_rounded, size: 16),
            filled: true,
            fillColor: colors.surfaceContainer,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.outlineVariant),
            ),
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ResearchReaderProvider.docTypeFilters.map((filter) {
              final isSelected = provider.docTypeFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(
                    filter,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected ? colors.onPrimary : colors.onSurface,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: colors.primary,
                  backgroundColor: colors.surfaceContainer,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => provider.setDocTypeFilter(filter),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildCompactDocumentStrip(
    ResearchReaderProvider provider,
    ColorScheme colors,
  ) {
    final docs = provider.filteredDocuments;
    return Column(
      children: docs.map((doc) {
        final isSelected = provider.selectedDocument?.id == doc.id;
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => provider.selectDocument(doc),
          child: Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? colors.primaryContainer.withValues(alpha: 0.45)
                  : colors.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? colors.primary : colors.outlineVariant,
              ),
            ),
            child: Row(
              children: [
                Text(
                  doc.courseCode,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    doc.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReaderToolbar(
    ResearchReaderProvider provider,
    ResearchDocumentModel doc,
    ColorScheme colors,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Previous Page',
                  onPressed: provider.currentPage > 1
                      ? provider.previousPage
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
                Flexible(
                  child: Text(
                    'Page ${provider.currentPage} / ${doc.pageCount}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next Page',
                  onPressed: provider.currentPage < doc.pageCount
                      ? provider.nextPage
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Zoom Out',
                onPressed: provider.zoomScale > 0.85
                    ? () => provider.setZoomScale(provider.zoomScale - 0.1)
                    : null,
                icon: const Icon(Icons.zoom_out_rounded, size: 18),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              ),
              Text(
                '${(provider.zoomScale * 100).round()}%',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                ),
              ),
              IconButton(
                tooltip: 'Zoom In',
                onPressed: provider.zoomScale < 1.40
                    ? () => provider.setZoomScale(provider.zoomScale + 0.1)
                    : null,
                icon: const Icon(Icons.zoom_in_rounded, size: 18),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmbeddedPdfPage(
    BuildContext context,
    ResearchReaderProvider provider,
    ResearchDocumentModel doc,
    ColorScheme colors,
  ) {
    final page = doc.pageAt(provider.currentPage);
    if (page == null) return const SizedBox.shrink();

    final scale = provider.zoomScale;
    final pageNotes = provider.currentPageAnnotations
        .where((a) => a.paragraphIndex < 0)
        .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Embedded Document Top Header Rule
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  doc.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'TAP PASSAGE TO ANNOTATE',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          Divider(color: colors.outlineVariant, height: 16),

          // Section Heading
          Text(
            page.heading,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 15 * scale,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),

          // Interactive Highlightable Paragraphs
          ...List.generate(page.paragraphs.length, (index) {
            final text = page.paragraphs[index];
            final annotation = provider.annotationForParagraph(
              page.pageNumber,
              index,
            );
            final style = annotation != null
                ? AnnotationColorHelper.resolve(annotation.colorToken, colors)
                : null;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _openAnnotationEditor(
                  context,
                  colors: colors,
                  pageNumber: page.pageNumber,
                  paragraphIndex: index,
                  initialExcerpt: text,
                  existing: annotation,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: style != null
                        ? style.container.withValues(alpha: 0.45)
                        : colors.surface.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border(
                      left: BorderSide(
                        color: style != null
                            ? style.accent
                            : colors.outlineVariant,
                        width: style != null ? 3.5 : 1.5,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        text,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 13 * scale,
                          height: 1.48,
                        ),
                      ),
                      if (annotation != null &&
                          annotation.stickyNote.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: style!.accent.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.sticky_note_2_rounded,
                                size: 13,
                                color: style.accent,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  annotation.stickyNote,
                                  style: TextStyle(
                                    color: colors.onSurface,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),

          // General Page Sticky Notes
          if (pageNotes.isNotEmpty) ...[
            Divider(color: colors.outlineVariant, height: 18),
            Text(
              'PAGE ${page.pageNumber} STICKY NOTES',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: colors.onSurfaceVariant,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 6),
            ...pageNotes.map((note) {
              final style = AnnotationColorHelper.resolve(
                note.colorToken,
                colors,
              );
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: style.container.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: style.accent),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.sticky_note_2_rounded,
                      size: 14,
                      color: style.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        note.stickyNote.isNotEmpty
                            ? note.stickyNote
                            : note.excerptText,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          // Footer Page Rule
          Divider(color: colors.outlineVariant, height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                doc.courseCode,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  color: colors.onSurfaceVariant,
                ),
              ),
              Text(
                'Page ${page.pageNumber} of ${doc.pageCount}',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnnotationsLedgerHeader(
    BuildContext context,
    ResearchReaderProvider provider,
    ColorScheme colors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _buildSectionHeader(
                'SYNCED ANNOTATIONS (${provider.annotations.length})',
                colors,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: () => _openExportSheet(context, colors),
              icon: const Icon(Icons.psychology_alt_rounded, size: 15),
              label: const Text(
                'Export to Tutor',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ResearchReaderProvider.annotationFilters.map((filter) {
              final isSelected = provider.annotationFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(
                    filter,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected ? colors.onPrimary : colors.onSurface,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: colors.primary,
                  backgroundColor: colors.surfaceContainer,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => provider.setAnnotationFilter(filter),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildAnnotationsLedgerList(
    BuildContext context,
    ResearchReaderProvider provider,
    ColorScheme colors,
  ) {
    final items = provider.filteredAnnotations;

    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Text(
          'Tap any passage in the PDF viewer to highlight or attach a sticky note.',
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
        ),
      );
    }

    return Column(
      children: items.map((ann) {
        final style = AnnotationColorHelper.resolve(ann.colorToken, colors);
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => provider.setPage(ann.pageNumber),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: style.container,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'PG ${ann.pageNumber} • ${style.label.toUpperCase()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: style.onContainer,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                          ),
                          if (ann.isExportedToTutor) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.cloud_done_outlined,
                              size: 13,
                              color: colors.secondary,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit Annotation',
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: colors.onSurfaceVariant,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          onPressed: () => _openAnnotationEditor(
                            context,
                            colors: colors,
                            pageNumber: ann.pageNumber,
                            paragraphIndex: ann.paragraphIndex,
                            initialExcerpt: ann.excerptText,
                            existing: ann,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete Annotation',
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 16,
                            color: colors.error,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          onPressed: () async {
                            await provider.deleteAnnotation(ann.id);
                            if (context.mounted) {
                              AppFeedback.showInfo(
                                context,
                                'Removed annotation from SQLite ledger.',
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  ann.excerptText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                if (ann.stickyNote.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    ann.stickyNote,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSectionHeader(String title, ColorScheme colors) {
    return Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        color: colors.onSurfaceVariant,
        letterSpacing: 0.8,
      ),
    );
  }

  void _openAnnotationEditor(
    BuildContext context, {
    required ColorScheme colors,
    required int pageNumber,
    required int paragraphIndex,
    required String initialExcerpt,
    DocumentAnnotationModel? existing,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AnnotationEditorSheet(
        pageNumber: pageNumber,
        paragraphIndex: paragraphIndex,
        initialExcerpt: initialExcerpt,
        existingAnnotation: existing,
      ),
    );
  }

  void _openExportSheet(BuildContext context, ColorScheme colors) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const ExportNotesSheet(),
    );
  }

  void _openDocumentCatalog(BuildContext context, ColorScheme colors) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const DocumentCatalogSheet(),
    );
  }
}
