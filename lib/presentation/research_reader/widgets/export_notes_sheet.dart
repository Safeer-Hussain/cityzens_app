import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_feedback.dart';
import '../../ai_tutor/ai_academic_tutor_view.dart';
import '../../ai_tutor/ai_tutor_provider.dart';
import '../research_reader_provider.dart';
import 'annotation_color_helper.dart';

class ExportNotesSheet extends StatefulWidget {
  const ExportNotesSheet({super.key});

  @override
  State<ExportNotesSheet> createState() => _ExportNotesSheetState();
}

class _ExportNotesSheetState extends State<ExportNotesSheet> {
  final Set<String> _selectedIds = {};
  String _synthesisMode = 'Executive Summary';
  bool _initializedSelection = false;

  static const List<String> _modes = [
    'Executive Summary',
    'Exam Key Takeaways',
    'Flashcard Quiz Prompt',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedSelection) {
      final annotations = context.read<ResearchReaderProvider>().annotations;
      _selectedIds.addAll(annotations.map((a) => a.id));
      _initializedSelection = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final readerProvider = context.watch<ResearchReaderProvider>();
    final doc = readerProvider.selectedDocument;
    final annotations = readerProvider.annotations;

    if (doc == null) {
      return const SizedBox.shrink();
    }

    final selectedAnnotations = annotations
        .where((a) => _selectedIds.contains(a.id))
        .toList();

    return Padding(
      padding: EdgeInsets.only(
        top: 16,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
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
                          Icons.psychology_alt_rounded,
                          color: colors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'READING SYNC BRIDGE',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                            Text(
                              'Export Notes to AI Tutor',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: colors.onSurfaceVariant,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'AI SYNTHESIS MODE',
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _modes.map((mode) {
                final isSelected = _synthesisMode == mode;
                return ChoiceChip(
                  label: Text(
                    mode,
                    style: TextStyle(
                      fontSize: 11,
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
                  onSelected: (_) => setState(() => _synthesisMode = mode),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'SELECT ANNOTATIONS (${selectedAnnotations.length}/${annotations.length})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    setState(() {
                      if (_selectedIds.length == annotations.length) {
                        _selectedIds.clear();
                      } else {
                        _selectedIds.addAll(annotations.map((a) => a.id));
                      }
                    });
                  },
                  child: Text(
                    _selectedIds.length == annotations.length
                        ? 'Deselect All'
                        : 'Select All',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
            if (annotations.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Text(
                  'No highlights or sticky notes recorded for this PDF yet. Tap any paragraph to create one.',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              )
            else
              ...annotations.map((ann) {
                final isChecked = _selectedIds.contains(ann.id);
                final style = AnnotationColorHelper.resolve(
                  ann.colorToken,
                  colors,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: colors.surfaceContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isChecked ? style.accent : colors.outlineVariant,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CheckboxListTile(
                      dense: true,
                      value: isChecked,
                      activeColor: style.accent,
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedIds.add(ann.id);
                          } else {
                            _selectedIds.remove(ann.id);
                          }
                        });
                      },
                      title: Text(
                        'Page ${ann.pageNumber}: ${ann.stickyNote.isNotEmpty ? ann.stickyNote : ann.excerptText}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        ann.isExportedToTutor
                            ? 'Previously synced to AI Tutor'
                            : style.label,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: selectedAnnotations.isEmpty
                        ? null
                        : () async {
                            final markdown = readerProvider.buildMarkdownExport(
                              selectedAnnotations,
                            );
                            await Clipboard.setData(
                              ClipboardData(text: markdown),
                            );
                            if (context.mounted) {
                              AppFeedback.showSuccess(
                                context,
                                'Copied ${selectedAnnotations.length} annotated notes as Markdown.',
                              );
                            }
                          },
                    icon: const Icon(Icons.copy_all_rounded, size: 16),
                    label: const Text('Copy Markdown'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: selectedAnnotations.isEmpty
                        ? null
                        : () async {
                            final aiTutorProvider = context
                                .read<AiTutorProvider>();
                            final ids = selectedAnnotations
                                .map((a) => a.id)
                                .toList();
                            await readerProvider.markExportedToTutor(ids);
                            if (!context.mounted) return;

                            // Trigger AI Academic Tutor synthesis stream and open tutor workspace
                            aiTutorProvider.importAnnotatedNotes(
                              document: doc,
                              annotations: selectedAnnotations,
                              synthesisMode: _synthesisMode,
                            );

                            Navigator.of(context).pop();
                            AppFeedback.showSuccess(
                              context,
                              'Exported ${selectedAnnotations.length} notes to AI Academic Tutor.',
                            );
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const AiAcademicTutorView(showAppBar: true),
                              ),
                            );
                          },
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: const Text('Send to AI Tutor'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
