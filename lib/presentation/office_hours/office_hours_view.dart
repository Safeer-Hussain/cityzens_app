import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../data/models/appointment_audit_entry.dart';
import '../../../data/models/faculty_member.dart';
import '../../../data/models/office_hour_appointment.dart';
import 'office_hours_provider.dart';
import 'widgets/book_appointment_sheet.dart';
import 'widgets/cancel_appointment_dialog.dart';
import 'widgets/reschedule_appointment_sheet.dart';

class OfficeHoursView extends StatefulWidget {
  const OfficeHoursView({super.key});

  @override
  State<OfficeHoursView> createState() => _OfficeHoursViewState();
}

class _OfficeHoursViewState extends State<OfficeHoursView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _masterScrollController = ScrollController();
  final ScrollController _detailScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OfficeHoursProvider>().loadData();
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
          'Faculty Office Hours Scheduler',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.w800,
            fontSize: isLandscape ? 14 : 17,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'View Audit Trail',
            icon: const Icon(Icons.history_edu_rounded, size: 20),
            onPressed: () =>
                context.read<OfficeHoursProvider>().setActiveTab(2),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_office_hours_book',
        onPressed: () {
          final provider = context.read<OfficeHoursProvider>();
          final faculty = provider.selectedFaculty;
          if (faculty == null) return;
          _openBookingSheet(
            context,
            colors: colors,
            faculty: faculty,
            dateKey: provider.selectedDateKey,
          );
        },
        icon: const Icon(Icons.add_alarm_rounded, size: 18),
        label: const Text(
          'Book 15m Slot',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
      body: Consumer<OfficeHoursProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.facultyMembers.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.facultyMembers.isEmpty) {
            return Center(
              child: Text(
                'No faculty office hours published.',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            );
          }

          return isLandscape
              ? _buildLandscapeLayout(context, provider, colors)
              : _buildPortraitLayout(context, provider, colors);
        },
      ),
    );
  }

  Widget _buildPortraitLayout(
    BuildContext context,
    OfficeHoursProvider provider,
    ColorScheme colors,
  ) {
    return RefreshIndicator(
      onRefresh: provider.loadData,
      child: SingleChildScrollView(
        controller: _masterScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSummaryBanner(provider, colors),
            const SizedBox(height: 10),
            _buildSegmentedTabs(provider, colors),
            const SizedBox(height: 10),
            _buildSearchBox(provider, colors),
            const SizedBox(height: 12),
            if (provider.activeTab == 0) ...[
              _buildSectionHeader('FACULTY DIRECTORY', colors),
              const SizedBox(height: 6),
              _buildFacultyList(provider, colors),
              const SizedBox(height: 12),
              _buildCalendarAndSlotsPane(context, provider, colors),
            ] else if (provider.activeTab == 1) ...[
              _buildTopicFilterChips(provider, colors),
              const SizedBox(height: 8),
              _buildAppointmentsList(context, provider, colors),
            ] else ...[
              _buildAuditActionChips(provider, colors),
              const SizedBox(height: 8),
              _buildAuditTrailList(provider, colors),
            ],
            const SizedBox(height: 84),
          ],
        ),
      ),
    );
  }

  Widget _buildLandscapeLayout(
    BuildContext context,
    OfficeHoursProvider provider,
    ColorScheme colors,
  ) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: SingleChildScrollView(
            controller: _masterScrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSummaryBanner(provider, colors),
                const SizedBox(height: 8),
                _buildSegmentedTabs(provider, colors),
                const SizedBox(height: 8),
                _buildSearchBox(provider, colors),
                const SizedBox(height: 8),
                _buildSectionHeader('FACULTY DIRECTORY', colors),
                const SizedBox(height: 6),
                _buildFacultyList(provider, colors),
                const SizedBox(height: 64),
              ],
            ),
          ),
        ),
        VerticalDivider(width: 1, color: colors.outlineVariant),
        Expanded(
          flex: 6,
          child: SingleChildScrollView(
            controller: _detailScrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (provider.activeTab == 0)
                  _buildCalendarAndSlotsPane(context, provider, colors)
                else if (provider.activeTab == 1) ...[
                  _buildTopicFilterChips(provider, colors),
                  const SizedBox(height: 6),
                  _buildAppointmentsList(context, provider, colors),
                ] else ...[
                  _buildAuditActionChips(provider, colors),
                  const SizedBox(height: 6),
                  _buildAuditTrailList(provider, colors),
                ],
                const SizedBox(height: 68),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryBanner(OfficeHoursProvider provider, ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          _buildStatCell(
            'Active',
            '${provider.activeAppointments.length}',
            colors.primary,
            colors,
          ),
          Container(width: 1, height: 24, color: colors.outlineVariant),
          _buildStatCell(
            'Faculty',
            '${provider.facultyMembers.length}',
            colors.secondary,
            colors,
          ),
          Container(width: 1, height: 24, color: colors.outlineVariant),
          _buildStatCell(
            'Audit Events',
            '${provider.auditLog.length}',
            colors.tertiary,
            colors,
          ),
        ],
      ),
    );
  }

  Widget _buildStatCell(
    String label,
    String value,
    Color accent,
    ColorScheme colors,
  ) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 15,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
            ),
          ),
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedTabs(OfficeHoursProvider provider, ColorScheme colors) {
    final labels = ['Schedule', 'Appointments', 'Audit Trail'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final isSelected = provider.activeTab == index;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => provider.setActiveTab(index),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  labels[index],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSearchBox(OfficeHoursProvider provider, ColorScheme colors) {
    return TextField(
      controller: _searchController,
      onChanged: provider.setSearchQuery,
      decoration: InputDecoration(
        hintText: 'Search faculty, course code, agenda, or reason...',
        hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
        prefixIcon: const Icon(Icons.search_rounded, size: 18),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                tooltip: 'Clear Search',
                icon: const Icon(Icons.clear_rounded, size: 16),
                onPressed: () {
                  _searchController.clear();
                  provider.setSearchQuery('');
                },
              )
            : null,
        filled: true,
        fillColor: colors.surfaceContainer,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
      ),
    );
  }

  Widget _buildFacultyList(OfficeHoursProvider provider, ColorScheme colors) {
    final list = provider.filteredFaculty;
    if (list.isEmpty) {
      return _buildEmptyCard('No faculty members match your search.', colors);
    }

    return Column(
      children: list.map((faculty) {
        final isSelected = provider.selectedFaculty?.id == faculty.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => provider.selectFaculty(faculty),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.primaryContainer.withValues(alpha: 0.55)
                    : colors.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? colors.primary : colors.outlineVariant,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: isSelected
                        ? colors.primary
                        : colors.secondaryContainer,
                    child: Text(
                      faculty.initials,
                      style: TextStyle(
                        color: isSelected
                            ? colors.onPrimary
                            : colors.onSecondaryContainer,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          faculty.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${faculty.courseCodes.join(", ")} | ${faculty.officeHoursLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 10,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${faculty.officeLocation} | ${faculty.availableDaysLabel}',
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
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCalendarAndSlotsPane(
    BuildContext context,
    OfficeHoursProvider provider,
    ColorScheme colors,
  ) {
    final faculty = provider.selectedFaculty;
    if (faculty == null) return const SizedBox.shrink();

    final availableDates = provider.availableDatesForFaculty(faculty);
    final slots = provider.slotsForSelection;
    final openCount = slots.where((s) => !s.isBooked).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader('AVAILABILITY CALENDAR (${faculty.name})', colors),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: availableDates.map((date) {
              final key = FacultyMemberModel.formatDateKey(date);
              final isSelected = key == provider.selectedDateKey;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(
                    DateFormat('EEE d MMM').format(date),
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
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => provider.selectDate(date),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _buildSectionHeader(
                '15-MINUTE CONSULTATION SLOTS',
                colors,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$openCount / ${slots.length} Open',
              style: TextStyle(
                color: colors.secondary,
                fontSize: 10,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: slots.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            mainAxisExtent: 56,
          ),
          itemBuilder: (context, index) {
            final slot = slots[index];
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                if (slot.isBooked) {
                  provider.setActiveTab(1);
                } else {
                  _openBookingSheet(
                    context,
                    colors: colors,
                    faculty: faculty,
                    dateKey: provider.selectedDateKey,
                    initialStartMinutes: slot.startMinutes,
                  );
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: slot.isBooked
                      ? colors.surfaceContainerHighest.withValues(alpha: 0.65)
                      : colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: slot.isBooked
                        ? colors.outlineVariant
                        : colors.secondary.withValues(alpha: 0.65),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      slot.rangeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: slot.isBooked
                            ? colors.onSurfaceVariant
                            : colors.onSurface,
                        fontSize: 11,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      slot.isBooked
                          ? 'RESERVED (TAP TO VIEW)'
                          : 'OPEN • 15 MIN',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: slot.isBooked ? colors.error : colors.secondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTopicFilterChips(
    OfficeHoursProvider provider,
    ColorScheme colors,
  ) {
    final options = ['All', ...OfficeHoursProvider.topicTags];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((tag) {
          final isSelected = provider.topicFilter == tag;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(
                tag,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? colors.onPrimary : colors.onSurface,
                ),
              ),
              selected: isSelected,
              selectedColor: colors.primary,
              backgroundColor: colors.surfaceContainer,
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => provider.setTopicFilter(tag),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAppointmentsList(
    BuildContext context,
    OfficeHoursProvider provider,
    ColorScheme colors,
  ) {
    final items = provider.filteredAppointments;
    if (items.isEmpty) {
      return _buildEmptyCard(
        'No appointments match your current topic filter.',
        colors,
      );
    }

    return Column(
      children: items
          .map((apt) => _buildAppointmentCard(context, apt, provider, colors))
          .toList(),
    );
  }

  Widget _buildAppointmentCard(
    BuildContext context,
    OfficeHourAppointmentModel apt,
    OfficeHoursProvider provider,
    ColorScheme colors,
  ) {
    final statusColor = apt.isCancelled
        ? colors.error
        : (apt.isRescheduled ? colors.tertiary : colors.secondary);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: apt.isCancelled
              ? colors.outlineVariant
              : statusColor.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  apt.facultyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  apt.status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${apt.dateKey} | ${apt.timeRangeLabel} | ${apt.confirmationCode}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.primary,
              fontSize: 10,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            apt.agendaDescription,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 11,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: apt.topicTags.map((tag) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    color: colors.onPrimaryContainer,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
          if (apt.isActive) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final faculty = provider.facultyById(apt.facultyId);
                      if (faculty == null) return;
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: colors.surface,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                        ),
                        builder: (_) => RescheduleAppointmentSheet(
                          appointment: apt,
                          faculty: faculty,
                        ),
                      );
                    },
                    icon: const Icon(Icons.update_rounded, size: 15),
                    label: const Text(
                      'Reschedule',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) =>
                            CancelAppointmentDialog(appointment: apt),
                      );
                    },
                    icon: Icon(
                      Icons.event_busy_rounded,
                      size: 15,
                      color: colors.error,
                    ),
                    label: Text(
                      'Cancel',
                      style: TextStyle(fontSize: 11, color: colors.error),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: colors.error.withValues(alpha: 0.6),
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAuditActionChips(
    OfficeHoursProvider provider,
    ColorScheme colors,
  ) {
    const actions = ['All', 'Created', 'Rescheduled', 'Cancelled'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: actions.map((action) {
          final isSelected = provider.auditActionFilter == action;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(
                action,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? colors.onPrimary : colors.onSurface,
                ),
              ),
              selected: isSelected,
              selectedColor: colors.primary,
              backgroundColor: colors.surfaceContainer,
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => provider.setAuditActionFilter(action),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAuditTrailList(
    OfficeHoursProvider provider,
    ColorScheme colors,
  ) {
    final entries = provider.filteredAuditLog;
    if (entries.isEmpty) {
      return _buildEmptyCard('No audit trail records found.', colors);
    }

    return Column(
      children: entries
          .map((entry) => _buildAuditEntryCard(entry, colors))
          .toList(),
    );
  }

  Widget _buildAuditEntryCard(
    AppointmentAuditEntryModel entry,
    ColorScheme colors,
  ) {
    final color = entry.action == 'cancelled'
        ? colors.error
        : (entry.action == 'rescheduled' ? colors.tertiary : colors.secondary);
    final formattedTime = DateFormat('MMM d, HH:mm')
        .format(DateTime.fromMillisecondsSinceEpoch(entry.timestamp));

    return Container(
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
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  entry.action.toUpperCase(),
                  style: TextStyle(
                    color: color,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  entry.facultyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                formattedTime,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 9,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            entry.transitionSummary,
            style: TextStyle(
              color: colors.primary,
              fontSize: 10,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
            ),
          ),
          if (entry.reason.trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              'Reason: ${entry.reason}',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyCard(String message, ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(18),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
      ),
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
        letterSpacing: 0.7,
      ),
    );
  }

  void _openBookingSheet(
    BuildContext context, {
    required ColorScheme colors,
    required FacultyMemberModel faculty,
    required String dateKey,
    int? initialStartMinutes,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BookAppointmentSheet(
        faculty: faculty,
        initialDateKey: dateKey,
        initialStartMinutes: initialStartMinutes,
      ),
    );
  }
}
