import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../data/models/document_annotation.dart';
import '../research_reader_provider.dart';
import 'annotation_color_helper.dart';

class AnnotationEditorSheet extends StatefulWidget {
  final int pageNumber;
  final int paragraphIndex;
  final String initialExcerpt;
  final DocumentAnnotationModel? existingAnnotation;

  const AnnotationEditorSheet({
    super.key,
    required this.pageNumber,
    this.paragraphIndex = -1,
    this.initialExcerpt = '',
    this.existingAnnotation,
  });

  @override
  State<AnnotationEditorSheet> createState() => _AnnotationEditorSheetState();
}

class _AnnotationEditorSheetState extends State<AnnotationEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _excerptController;
  late TextEditingController _noteController;

  String _annotationType = 'both';
  String _colorToken = 'primary';

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAnnotation;
    _excerptController = TextEditingController(
      text: existing?.excerptText ?? widget.initialExcerpt,
    );
    _noteController = TextEditingController(text: existing?.stickyNote ?? '');
    _annotationType =
        existing?.annotationType ??
        (widget.initialExcerpt.isNotEmpty ? 'both' : 'sticky_note');
    _colorToken = existing?.colorToken ?? 'primary';
  }

  @override
  void dispose() {
    _excerptController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final provider = context.read<ResearchReaderProvider>();
    final isEditing = widget.existingAnnotation != null;

    return Padding(
      padding: EdgeInsets.only(
        top: 16,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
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
                            Icons.edit_note_rounded,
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
                                'PAGE ${widget.pageNumber} ANNOTATION',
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
                                isEditing
                                    ? 'Edit Highlight & Note'
                                    : 'Add Highlight & Sticky Note',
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
              const SizedBox(height: 14),
              Text(
                'ANNOTATION MODE',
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
                children: [
                  _buildTypeChip('both', 'Highlight + Note', colors),
                  _buildTypeChip('highlight', 'Highlight Only', colors),
                  _buildTypeChip('sticky_note', 'Sticky Note', colors),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'HIGHLIGHT CATEGORY',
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
                children: ResearchReaderProvider.colorTokens.map((token) {
                  final style = AnnotationColorHelper.resolve(token, colors);
                  final isSelected = _colorToken == token;
                  return ChoiceChip(
                    label: Text(
                      style.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? style.onContainer
                            : colors.onSurface,
                      ),
                    ),
                    avatar: Icon(Icons.circle, size: 12, color: style.accent),
                    selected: isSelected,
                    selectedColor: style.container,
                    backgroundColor: colors.surfaceContainer,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _colorToken = token),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _excerptController,
                maxLines: 3,
                minLines: 2,
                decoration: InputDecoration(
                  labelText: 'Highlighted Passage / Quote',
                  hintText: 'Select paragraph or paste quoted text...',
                  filled: true,
                  fillColor: colors.surfaceContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  final excerptEmpty = value == null || value.trim().isEmpty;
                  if (_annotationType != 'sticky_note' && excerptEmpty) {
                    return 'Highlighted passage cannot be empty.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              if (_annotationType != 'highlight') ...[
                TextFormField(
                  controller: _noteController,
                  maxLines: 3,
                  minLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Sticky Note Commentary',
                    hintText: 'Write synthesis note, formula reminder, or question...',
                    filled: true,
                    fillColor: colors.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (_annotationType == 'sticky_note' &&
                        (value == null || value.trim().isEmpty)) {
                      return 'Sticky note text is required in Sticky Note mode.';
                    }
                    if (_annotationType == 'both' &&
                        (value == null || value.trim().isEmpty) &&
                        _excerptController.text.trim().isEmpty) {
                      return 'Enter note text or highlighted quote.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],
              FilledButton.icon(
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;

                  if (isEditing) {
                    await provider.updateAnnotation(
                      widget.existingAnnotation!,
                      excerptText: _excerptController.text,
                      stickyNote: _annotationType == 'highlight'
                          ? ''
                          : _noteController.text,
                      annotationType: _annotationType,
                      colorToken: _colorToken,
                    );
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      AppFeedback.showSuccess(
                        context,
                        'Annotation updated in local SQLite ledger.',
                      );
                    }
                  } else {
                    final created = await provider.addAnnotation(
                      pageNumber: widget.pageNumber,
                      paragraphIndex: widget.paragraphIndex,
                      excerptText: _excerptController.text,
                      stickyNote: _annotationType == 'highlight'
                          ? ''
                          : _noteController.text,
                      annotationType: _annotationType,
                      colorToken: _colorToken,
                    );
                    if (context.mounted && created != null) {
                      Navigator.of(context).pop();
                      AppFeedback.showSuccess(
                        context,
                        'Saved annotation on Page ${widget.pageNumber} to SQLite.',
                      );
                    }
                  }
                },
                icon: const Icon(Icons.save_rounded, size: 18),
                label: Text(
                  isEditing ? 'Update Annotation' : 'Save Highlight & Note',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeChip(String value, String label, ColorScheme colors) {
    final isSelected = _annotationType == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? colors.onPrimary : colors.onSurface,
        ),
      ),
      selected: isSelected,
      selectedColor: colors.primary,
      backgroundColor: colors.surfaceContainer,
      showCheckmark: false,
      onSelected: (_) => setState(() => _annotationType = value),
    );
  }
}
