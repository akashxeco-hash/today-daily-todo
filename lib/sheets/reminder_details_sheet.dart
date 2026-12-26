import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:uuid/uuid.dart';

import '../data/date_formatters.dart';
import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../models/reminder_list.dart';
import '../models/subtask_item.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import '../widgets/inline_calendar_picker.dart';
import '../widgets/list_icon_badge.dart';
import '../widgets/reminder_checkbox.dart';

/// Draggable iOS Reminder Details Inspector modal (`Cancel` | `Details` | `Done`)
/// containing all 4 Apple Reminders Inset Grouped cards.
Future<void> showReminderDetailsSheet({
  required BuildContext context,
  required ReminderItem reminder,
  required List<ReminderList> lists,
  required List<String> allExistingTags,
  required Future<void> Function(ReminderItem updated) onSave,
  bool isNew = false,
}) {
  return showCupertinoModalPopup<void>(
    context: context,
    barrierColor: const Color(0x66000000),
    builder: (ctx) => _ReminderDetailsSheet(
      reminder: reminder,
      lists: lists,
      allExistingTags: allExistingTags,
      onSave: onSave,
      isNew: isNew,
    ),
  );
}

class _ReminderDetailsSheet extends StatefulWidget {
  const _ReminderDetailsSheet({
    required this.reminder,
    required this.lists,
    required this.allExistingTags,
    required this.onSave,
    required this.isNew,
  });

  final ReminderItem reminder;
  final List<ReminderList> lists;
  final List<String> allExistingTags;
  final Future<void> Function(ReminderItem updated) onSave;
  final bool isNew;

  @override
  State<_ReminderDetailsSheet> createState() => _ReminderDetailsSheetState();
}

class _ReminderDetailsSheetState extends State<_ReminderDetailsSheet> {
  static const _uuid = Uuid();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _tagCtrl;
  late final TextEditingController _subtaskCtrl;

  late bool _hasDate;
  late bool _hasTime;
  late DateTime _selectedDate;
  late int _hour;
  late int _minute;
  late RepeatRule _repeatRule;
  late ReminderPriority _priority;
  late bool _isFlagged;
  late String _listId;
  late List<String> _tags;
  late List<SubtaskItem> _subtasks;

  bool _calendarExpanded = false;
  bool _timeWheelExpanded = false;

  @override
  void initState() {
    super.initState();
    final r = widget.reminder;
    final now = DateTime.now();
    _titleCtrl = TextEditingController(text: r.title);
    _notesCtrl = TextEditingController(text: r.notes);
    _urlCtrl = TextEditingController(text: r.url);
    _tagCtrl = TextEditingController();
    _subtaskCtrl = TextEditingController();

    _hasDate = r.dueDate != null;
    _hasTime = r.hasTime;
    _selectedDate = r.dueDate != null
        ? DateFormatters.dateOnly(r.dueDate!)
        : DateFormatters.dateOnly(now);
    _hour = r.hasTime && r.dueDate != null ? r.dueDate!.hour : (now.hour + 1) % 24;
    _minute = r.hasTime && r.dueDate != null ? r.dueDate!.minute : 0;
    _repeatRule = r.repeatRule;
    _priority = r.priority;
    _isFlagged = r.isFlagged;
    _listId = r.listId;
    _tags = List<String>.from(r.tags);
    _subtasks = List<SubtaskItem>.from(r.subtasks);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _urlCtrl.dispose();
    _tagCtrl.dispose();
    _subtaskCtrl.dispose();
    super.dispose();
  }

  DateTime? get _computedDueDate {
    if (!_hasDate) return null;
    if (_hasTime) {
      return DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _hour,
        _minute,
      );
    }
    return DateFormatters.dateOnly(_selectedDate);
  }

  void _addTag(String raw) {
    final clean = raw.trim().toLowerCase().replaceAll('#', '').replaceAll(' ', '-');
    if (clean.isEmpty) return;
    if (!_tags.contains(clean)) {
      AppleHaptics.light();
      setState(() {
        _tags.add(clean);
      });
    }
    _tagCtrl.clear();
  }

  void _addSubtask(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return;
    AppleHaptics.light();
    setState(() {
      _subtasks.add(
        SubtaskItem(
          id: _uuid.v4(),
          reminderId: widget.reminder.id,
          title: clean,
          isCompleted: false,
          sortOrder: _subtasks.length,
        ),
      );
    });
    _subtaskCtrl.clear();
  }

  Future<void> _pickRepeat() async {
    AppleHaptics.selection();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Repeat'),
        actions: [
          for (final rule in RepeatRule.values)
            CupertinoActionSheetAction(
              onPressed: () {
                AppleHaptics.selection();
                setState(() => _repeatRule = rule);
                Navigator.of(ctx).pop();
              },
              child: Text(rule == _repeatRule ? '✓ ${rule.label}' : rule.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<void> _pickPriority() async {
    AppleHaptics.selection();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Priority'),
        actions: [
          for (final p in ReminderPriority.values)
            CupertinoActionSheetAction(
              onPressed: () {
                AppleHaptics.selection();
                setState(() => _priority = p);
                Navigator.of(ctx).pop();
              },
              child: Text(p == _priority ? '✓ ${p.label}' : p.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<void> _pickList() async {
    AppleHaptics.selection();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('List'),
        actions: [
          for (final l in widget.lists)
            CupertinoActionSheetAction(
              onPressed: () {
                AppleHaptics.selection();
                setState(() => _listId = l.id);
                Navigator.of(ctx).pop();
              },
              child: Text(l.id == _listId ? '✓ ${l.name}' : l.name),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.92;
    final canSave = _titleCtrl.text.trim().isNotEmpty;
    final selectedList = widget.lists.firstWhere(
      (l) => l.id == _listId,
      orElse: () => widget.lists.first,
    );
    final unusedSuggestions = widget.allExistingTags
        .where((t) => !_tags.contains(t))
        .take(8)
        .toList();

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: palette.groupedCanvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 38,
            height: 4.5,
            decoration: BoxDecoration(
              color: palette.grabber,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          // Header: Cancel | Details / New Reminder | Done.
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
            child: Row(
              children: [
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: AppleTypography.body(palette.blue),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      widget.isNew ? 'New Reminder' : 'Details',
                      style: AppleTypography.navTitle(palette.labelPrimary),
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  onPressed: canSave
                      ? () async {
                          AppleHaptics.light();
                          final nav = Navigator.of(context);
                          final updated = widget.reminder.copyWith(
                            title: _titleCtrl.text.trim(),
                            notes: _notesCtrl.text.trim(),
                            url: _urlCtrl.text.trim(),
                            dueDate: _computedDueDate,
                            clearDueDate: !_hasDate,
                            hasTime: _hasDate && _hasTime,
                            repeatRule: _hasDate ? _repeatRule : RepeatRule.never,
                            priority: _priority,
                            isFlagged: _isFlagged,
                            listId: _listId,
                            tags: _tags,
                            subtasks: _subtasks,
                          );
                          await widget.onSave(updated);
                          if (mounted) nav.pop();
                        }
                      : null,
                  child: Text(
                    widget.isNew ? 'Add' : 'Done',
                    style: AppleTypography.navTitle(
                      canSave ? palette.blue : palette.labelTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              physics: AppleSprings.scrollPhysics,
              padding: EdgeInsets.fromLTRB(16, 10, 16, bottomInset + 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // CARD 1: Title, Notes, URL.
                  _GroupedCard(
                    palette: palette,
                    children: [
                      CupertinoTextField(
                        controller: _titleCtrl,
                        autofocus: widget.isNew,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: null,
                        textCapitalization: TextCapitalization.sentences,
                        placeholder: 'Title',
                        placeholderStyle:
                            AppleTypography.body(palette.labelTertiary),
                        style: AppleTypography.body(palette.labelPrimary),
                        onChanged: (_) => setState(() {}),
                      ),
                      _insetSep(palette),
                      CupertinoTextField(
                        controller: _notesCtrl,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: null,
                        maxLines: 4,
                        minLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                        placeholder: 'Notes',
                        placeholderStyle:
                            AppleTypography.subheadline(palette.labelTertiary),
                        style:
                            AppleTypography.subheadline(palette.labelPrimary),
                      ),
                      _insetSep(palette),
                      CupertinoTextField(
                        controller: _urlCtrl,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: null,
                        keyboardType: TextInputType.url,
                        placeholder: 'URL',
                        placeholderStyle:
                            AppleTypography.subheadline(palette.labelTertiary),
                        style: AppleTypography.subheadline(palette.blue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // CARD 2: Date (inline calendar), Time (wheel picker), Repeat.
                  _GroupedCard(
                    palette: palette,
                    children: [
                      _InspectorSwitchRow(
                        iconBg: palette.red,
                        icon: CupertinoIcons.calendar,
                        title: 'Date',
                        subtitle: _hasDate
                            ? DateFormatters.fullDayDate(_selectedDate)
                            : null,
                        value: _hasDate,
                        palette: palette,
                        onTapRow: _hasDate
                            ? () {
                                AppleHaptics.selection();
                                setState(() {
                                  _calendarExpanded = !_calendarExpanded;
                                  if (_calendarExpanded) {
                                    _timeWheelExpanded = false;
                                  }
                                });
                              }
                            : null,
                        onChanged: (val) {
                          AppleHaptics.light();
                          setState(() {
                            _hasDate = val;
                            _calendarExpanded = val;
                            if (!val) {
                              _hasTime = false;
                              _timeWheelExpanded = false;
                              _repeatRule = RepeatRule.never;
                            }
                          });
                        },
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 260),
                        curve: AppleSprings.smoothOut,
                        child: _hasDate && _calendarExpanded
                            ? Column(
                                children: [
                                  _insetSep(palette, left: 0),
                                  InlineCalendarPicker(
                                    selectedDate: _selectedDate,
                                    onSelected: (day) {
                                      setState(() => _selectedDate = day);
                                    },
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                      _insetSep(palette, left: 56),
                      _InspectorSwitchRow(
                        iconBg: palette.blue,
                        icon: CupertinoIcons.clock_fill,
                        title: 'Time',
                        subtitle: _hasTime
                            ? DateFormatters.time(
                                DateTime(2026, 1, 1, _hour, _minute),
                              )
                            : null,
                        value: _hasTime,
                        palette: palette,
                        onTapRow: _hasTime
                            ? () {
                                AppleHaptics.selection();
                                setState(() {
                                  _timeWheelExpanded = !_timeWheelExpanded;
                                  if (_timeWheelExpanded) {
                                    _calendarExpanded = false;
                                  }
                                });
                              }
                            : null,
                        onChanged: (val) {
                          AppleHaptics.light();
                          setState(() {
                            if (val && !_hasDate) _hasDate = true;
                            _hasTime = val;
                            _timeWheelExpanded = val;
                            if (val) _calendarExpanded = false;
                          });
                        },
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 260),
                        curve: AppleSprings.smoothOut,
                        child: _hasTime && _timeWheelExpanded
                            ? SizedBox(
                                height: 176,
                                child: CupertinoDatePicker(
                                  mode: CupertinoDatePickerMode.time,
                                  initialDateTime: DateTime(
                                    _selectedDate.year,
                                    _selectedDate.month,
                                    _selectedDate.day,
                                    _hour,
                                    _minute,
                                  ),
                                  onDateTimeChanged: (dt) {
                                    AppleHaptics.selection();
                                    setState(() {
                                      _hour = dt.hour;
                                      _minute = dt.minute;
                                    });
                                  },
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      if (_hasDate) ...[
                        _insetSep(palette, left: 56),
                        _InspectorValueRow(
                          iconBg: palette.slate,
                          icon: CupertinoIcons.repeat,
                          title: 'Repeat',
                          valueText: _repeatRule.label,
                          palette: palette,
                          onTap: _pickRepeat,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),

                  // CARD 3: Tags editor.
                  _GroupedCard(
                    palette: palette,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _MiniIcon(
                                  color: palette.charcoal,
                                  icon: CupertinoIcons.number,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: CupertinoTextField(
                                    controller: _tagCtrl,
                                    padding: EdgeInsets.zero,
                                    decoration: null,
                                    placeholder: 'Add tag (e.g. work)',
                                    placeholderStyle: AppleTypography.body(
                                      palette.labelTertiary,
                                    ),
                                    style: AppleTypography.body(
                                      palette.labelPrimary,
                                    ),
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: _addTag,
                                  ),
                                ),
                                CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  minimumSize: Size.zero,
                                  onPressed: () => _addTag(_tagCtrl.text),
                                  child: Text(
                                    'Add',
                                    style: AppleTypography.subheadline(
                                      palette.blue,
                                    ).copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                            if (_tags.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final tag in _tags)
                                    GestureDetector(
                                      onTap: () {
                                        AppleHaptics.light();
                                        setState(() => _tags.remove(tag));
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.blue,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '#$tag',
                                              style: AppleTypography.footnote(
                                                CupertinoColors.white,
                                              ).copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(
                                              CupertinoIcons.xmark,
                                              size: 11,
                                              color: CupertinoColors.white,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                            if (unusedSuggestions.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final sug in unusedSuggestions)
                                    GestureDetector(
                                      onTap: () => _addTag(sug),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.pillFill,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          '+ #$sug',
                                          style: AppleTypography.caption(
                                            palette.labelSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // CARD 4: Flag, Priority, List mover, Subtasks.
                  _GroupedCard(
                    palette: palette,
                    children: [
                      _InspectorSwitchRow(
                        iconBg: palette.orange,
                        icon: CupertinoIcons.flag_fill,
                        title: 'Flag',
                        value: _isFlagged,
                        palette: palette,
                        onChanged: (val) {
                          AppleHaptics.light();
                          setState(() => _isFlagged = val);
                        },
                      ),
                      _insetSep(palette, left: 56),
                      _InspectorValueRow(
                        iconBg: palette.blue,
                        icon: CupertinoIcons.exclamationmark,
                        title: 'Priority',
                        valueText: _priority.label,
                        palette: palette,
                        onTap: _pickPriority,
                      ),
                      _insetSep(palette, left: 56),
                      _InspectorValueRow(
                        iconBg: ApplePalette.swatchColor(
                          selectedList.colorKey,
                          palette.isDark,
                        ),
                        icon: null,
                        customLeading: ListIconBadge.forCustom(
                          colorKey: selectedList.colorKey,
                          iconKey: selectedList.iconKey,
                          isDark: palette.isDark,
                          size: 28,
                        ),
                        title: 'List',
                        valueText: selectedList.name,
                        palette: palette,
                        onTap: _pickList,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Subtasks nested editor card.
                  Padding(
                    padding: const EdgeInsets.only(left: 14, bottom: 6),
                    child: Text(
                      'SUBTASKS',
                      style: AppleTypography.eyebrow(palette.labelSecondary),
                    ),
                  ),
                  _GroupedCard(
                    palette: palette,
                    children: [
                      for (var i = 0; i < _subtasks.length; i++) ...[
                        Row(
                          children: [
                            ReminderCheckbox(
                              checked: _subtasks[i].isCompleted,
                              accentColor: palette.blue,
                              size: 20,
                              onChanged: () {
                                setState(() {
                                  _subtasks[i] = _subtasks[i].copyWith(
                                    isCompleted: !_subtasks[i].isCompleted,
                                  );
                                });
                              },
                            ),
                            Expanded(
                              child: Text(
                                _subtasks[i].title,
                                style: AppleTypography.body(
                                  _subtasks[i].isCompleted
                                      ? palette.labelSecondary
                                      : palette.labelPrimary,
                                ).copyWith(
                                  fontSize: 16,
                                  decoration: _subtasks[i].isCompleted
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              onPressed: () {
                                AppleHaptics.light();
                                setState(() => _subtasks.removeAt(i));
                              },
                              child: Icon(
                                CupertinoIcons.minus_circle_fill,
                                size: 20,
                                color: palette.red,
                              ),
                            ),
                          ],
                        ),
                        _insetSep(palette, left: 46),
                      ],
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.plus_circle_fill,
                              size: 22,
                              color: palette.green,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: CupertinoTextField(
                                controller: _subtaskCtrl,
                                padding: EdgeInsets.zero,
                                decoration: null,
                                placeholder: 'Add Subtask',
                                placeholderStyle: AppleTypography.body(
                                  palette.labelTertiary,
                                ).copyWith(fontSize: 16),
                                style: AppleTypography.body(
                                  palette.labelPrimary,
                                ).copyWith(fontSize: 16),
                                textInputAction: TextInputAction.done,
                                onSubmitted: _addSubtask,
                              ),
                            ),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              onPressed: () => _addSubtask(_subtaskCtrl.text),
                              child: Text(
                                'Add',
                                style: AppleTypography.subheadline(palette.blue)
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _insetSep(ApplePalette palette, {double left = 14}) => Padding(
        padding: EdgeInsets.only(left: left),
        child: Container(
          height: ApplePalette.hairline,
          color: palette.separator,
        ),
      );
}

class _GroupedCard extends StatelessWidget {
  const _GroupedCard({
    required this.palette,
    required this.children,
  });

  final ApplePalette palette;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: ShapeBorderClipper(shape: ApplePalette.squircle()),
      child: ColoredBox(
        color: palette.elevatedCard,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _MiniIcon extends StatelessWidget {
  const _MiniIcon({required this.color, required this.icon});
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 17, color: CupertinoColors.white),
    );
  }
}

class _InspectorSwitchRow extends StatelessWidget {
  const _InspectorSwitchRow({
    required this.iconBg,
    required this.icon,
    required this.title,
    required this.value,
    required this.palette,
    required this.onChanged,
    this.subtitle,
    this.onTapRow,
  });

  final Color iconBg;
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ApplePalette palette;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTapRow;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTapRow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            _MiniIcon(color: iconBg, icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppleTypography.body(palette.labelPrimary),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppleTypography.caption(palette.blue),
                    ),
                ],
              ),
            ),
            CupertinoSwitch(
              value: value,
              activeTrackColor: palette.green,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _InspectorValueRow extends StatelessWidget {
  const _InspectorValueRow({
    required this.iconBg,
    required this.icon,
    required this.title,
    required this.valueText,
    required this.palette,
    required this.onTap,
    this.customLeading,
  });

  final Color iconBg;
  final IconData? icon;
  final Widget? customLeading;
  final String title;
  final String valueText;
  final ApplePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            customLeading ?? _MiniIcon(color: iconBg, icon: icon!),
            const SizedBox(width: 12),
            Text(
              title,
              style: AppleTypography.body(palette.labelPrimary),
            ),
            const Spacer(),
            Text(
              valueText,
              style: AppleTypography.body(palette.labelSecondary),
            ),
            const SizedBox(width: 4),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 16,
              color: palette.labelTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
