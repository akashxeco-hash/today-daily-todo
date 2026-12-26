import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:uuid/uuid.dart';

import '../data/date_formatters.dart';
import '../data/natural_language_parser.dart';
import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../models/reminder_list.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import '../widgets/inline_calendar_picker.dart';
import '../widgets/liquid_glass.dart';

/// Opens the iOS 26 Liquid Glass New Reminder sheet (exact match to Screenshot 2)
/// with live blue natural-language date/time highlighting, `Title: ...` pill,
/// `Notes & URL` card, and `Date & Time` + `Urgent` alarm toggle card.
Future<void> showNewReminderSheet({
  required BuildContext context,
  required List<ReminderList> lists,
  required String defaultListId,
  DateTime? initialDueDate,
  bool initialUrgent = false,
  String? initialSectionId,
  required Future<ReminderItem> Function(ReminderItem draft) onCreate,
}) {
  return showCupertinoModalPopup<void>(
    context: context,
    barrierColor: const Color(0x52000000),
    builder: (ctx) => _NewReminderSheet(
      lists: lists,
      defaultListId: defaultListId,
      initialDueDate: initialDueDate,
      initialUrgent: initialUrgent,
      initialSectionId: initialSectionId,
      onCreate: onCreate,
    ),
  );
}

class _HighlightTextController extends TextEditingController {
  int? highlightStart;
  int? highlightEnd;
  Color highlightColor = const Color(0xFF007AFF);

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final s = highlightStart;
    final e = highlightEnd;
    if (s == null || e == null || s < 0 || e > text.length || e <= s) {
      return TextSpan(text: text, style: style);
    }
    return TextSpan(
      style: style,
      children: [
        TextSpan(text: text.substring(0, s)),
        TextSpan(
          text: text.substring(s, e),
          style: style?.copyWith(color: highlightColor),
        ),
        TextSpan(text: text.substring(e)),
      ],
    );
  }
}

class _NewReminderSheet extends StatefulWidget {
  const _NewReminderSheet({
    required this.lists,
    required this.defaultListId,
    required this.initialDueDate,
    required this.initialUrgent,
    required this.initialSectionId,
    required this.onCreate,
  });

  final List<ReminderList> lists;
  final String defaultListId;
  final DateTime? initialDueDate;
  final bool initialUrgent;
  final String? initialSectionId;
  final Future<ReminderItem> Function(ReminderItem draft) onCreate;

  @override
  State<_NewReminderSheet> createState() => _NewReminderSheetState();
}

class _NewReminderSheetState extends State<_NewReminderSheet> {
  final _titleCtrl = _HighlightTextController();
  final _notesCtrl = TextEditingController();

  ParsedReminderInput _parsed =
      const ParsedReminderInput(rawText: '', cleanTitle: '');

  late bool _hasDate;
  late bool _hasTime;
  late bool _isUrgent;
  late DateTime _selectedDate;
  late int _hour;
  late int _minute;
  RepeatRule _repeat = RepeatRule.never;
  late String _listId;

  bool _showCalendar = false;
  bool _showTimePicker = false;
  bool _manualDateTouched = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _listId = widget.defaultListId;
    _hasDate = widget.initialDueDate != null;
    _hasTime = false;
    _isUrgent = widget.initialUrgent;
    _selectedDate = widget.initialDueDate ??
        DateTime(now.year, now.month, now.day + 1);
    _hour = 7;
    _minute = 0;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _onTitleChanged(String raw) {
    final p = NaturalLanguageParser.parse(raw);
    _titleCtrl.highlightStart = p.highlightStart;
    _titleCtrl.highlightEnd = p.highlightEnd;
    setState(() {
      _parsed = p;
      if (p.hasMatch && !_manualDateTouched && p.dueDate != null) {
        _hasDate = true;
        _selectedDate = DateFormatters.dateOnly(p.dueDate!);
        if (p.hasTime) {
          _hasTime = true;
          _hour = p.dueDate!.hour;
          _minute = p.dueDate!.minute;
        }
        if (p.repeatRule != RepeatRule.never) {
          _repeat = p.repeatRule;
        }
      }
    });
  }

  DateTime? get _computedDue {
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

  String _friendlyDayLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateFormatters.dateOnly(now);
    final diff = DateFormatters.dateOnly(date).difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return DateFormatters.shortDayDate(date);
  }

  Future<void> _submit() async {
    final title = _parsed.hasMatch
        ? _parsed.cleanTitle
        : _titleCtrl.text.trim();
    if (title.isEmpty) return;

    AppleHaptics.light();
    final rawNotes = _notesCtrl.text.trim();
    final looksLikeUrl =
        rawNotes.startsWith('http://') || rawNotes.startsWith('https://');

    final nav = Navigator.of(context);
    await widget.onCreate(
      ReminderItem(
        id: const Uuid().v4(),
        listId: _listId,
        sectionId: widget.initialSectionId,
        title: title,
        notes: looksLikeUrl ? '' : rawNotes,
        url: looksLikeUrl ? rawNotes : '',
        dueDate: _computedDue,
        hasTime: _hasDate && _hasTime,
        repeatRule: _hasDate ? _repeat : RepeatRule.never,
        isUrgent: _isUrgent,
        sortOrder: 0,
        createdAt: DateTime.now(),
        notificationId: 0,
      ),
    );
    if (mounted) nav.pop();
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
    _titleCtrl.highlightColor = palette.blue;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.90;
    final canSave = _titleCtrl.text.trim().isNotEmpty;
    final selectedList = widget.lists.firstWhere(
      (l) => l.id == _listId,
      orElse: () => widget.lists.first,
    );

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: palette.groupedCanvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Top floating circular header (X | New Reminder | ✓) matching Screenshot 2.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                LiquidGlassCircleButton(
                  icon: CupertinoIcons.xmark,
                  size: 40,
                  iconSize: 18,
                  semanticLabel: 'Cancel',
                  onPressed: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'New Reminder',
                      style: AppleTypography.navTitle(palette.labelPrimary)
                          .copyWith(fontSize: 18),
                    ),
                  ),
                ),
                LiquidGlassCircleButton(
                  icon: CupertinoIcons.checkmark,
                  size: 40,
                  iconSize: 20,
                  fillColor: canSave ? palette.blue : palette.labelTertiary,
                  iconColor: CupertinoColors.white,
                  glow: canSave,
                  semanticLabel: 'Save',
                  onPressed: canSave ? _submit : () {},
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              physics: AppleSprings.scrollPhysics,
              padding: EdgeInsets.fromLTRB(16, 6, 16, bottomInset + 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Title Card with live NLP date highlight + "Title: ..." pill.
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    decoration: BoxDecoration(
                      color: palette.elevatedCard,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: CupertinoTextField(
                                controller: _titleCtrl,
                                autofocus: true,
                                padding: EdgeInsets.zero,
                                decoration: null,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                placeholder: 'Title (e.g. Water plants at 7am)',
                                placeholderStyle: AppleTypography.body(
                                  palette.labelTertiary,
                                ),
                                style: AppleTypography.body(
                                  palette.labelPrimary,
                                ),
                                onChanged: _onTitleChanged,
                                onSubmitted: (_) => _submit(),
                              ),
                            ),
                            if (_titleCtrl.text.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  _titleCtrl.clear();
                                  _onTitleChanged('');
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: Icon(
                                    CupertinoIcons.xmark_circle_fill,
                                    size: 18,
                                    color: palette.labelTertiary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: AppleSprings.smoothOut,
                          child: _parsed.hasMatch
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.pillFill,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: 'Title: ',
                                            style: AppleTypography.footnote(
                                              palette.labelSecondary,
                                            ),
                                          ),
                                          TextSpan(
                                            text: _parsed.cleanTitle,
                                            style: AppleTypography.footnote(
                                              palette.labelPrimary,
                                            ).copyWith(
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Notes & URL Card.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: palette.elevatedCard,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: CupertinoTextField(
                      controller: _notesCtrl,
                      padding: EdgeInsets.zero,
                      decoration: null,
                      maxLines: 3,
                      minLines: 1,
                      placeholder: 'Notes & URL',
                      placeholderStyle: AppleTypography.body(
                        palette.labelTertiary,
                      ),
                      style: AppleTypography.body(palette.labelPrimary),
                    ),
                  ),

                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.only(left: 16, bottom: 7),
                    child: Text(
                      'Date & Time',
                      style: AppleTypography.subheadline(palette.labelSecondary)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),

                  // Date & Time + Urgent Alarm Card.
                  Container(
                    decoration: BoxDecoration(
                      color: palette.elevatedCard,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
                        _CleanSwitchRow(
                          icon: CupertinoIcons.calendar,
                          title: 'Date',
                          subtitle: _hasDate
                              ? _friendlyDayLabel(_selectedDate)
                              : null,
                          value: _hasDate,
                          palette: palette,
                          onTap: _hasDate
                              ? () => setState(() {
                                    _showCalendar = !_showCalendar;
                                    if (_showCalendar) _showTimePicker = false;
                                  })
                              : null,
                          onChanged: (v) {
                            AppleHaptics.light();
                            setState(() {
                              _manualDateTouched = true;
                              _hasDate = v;
                              _showCalendar = v;
                              if (!v) {
                                _hasTime = false;
                                _showTimePicker = false;
                                _repeat = RepeatRule.never;
                              }
                            });
                          },
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: AppleSprings.smoothOut,
                          child: _hasDate && _showCalendar
                              ? InlineCalendarPicker(
                                  selectedDate: _selectedDate,
                                  onSelected: (d) =>
                                      setState(() => _selectedDate = d),
                                )
                              : const SizedBox.shrink(),
                        ),
                        _sep(palette),
                        _CleanSwitchRow(
                          icon: CupertinoIcons.clock,
                          title: 'Time',
                          subtitle: _hasTime
                              ? DateFormatters.time(
                                  DateTime(2026, 1, 1, _hour, _minute),
                                )
                              : null,
                          value: _hasTime,
                          palette: palette,
                          onTap: _hasTime
                              ? () => setState(() {
                                    _showTimePicker = !_showTimePicker;
                                    if (_showTimePicker) _showCalendar = false;
                                  })
                              : null,
                          onChanged: (v) {
                            AppleHaptics.light();
                            setState(() {
                              _manualDateTouched = true;
                              if (v && !_hasDate) _hasDate = true;
                              _hasTime = v;
                              _showTimePicker = v;
                              if (v) _showCalendar = false;
                            });
                          },
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: AppleSprings.smoothOut,
                          child: _hasTime && _showTimePicker
                              ? SizedBox(
                                  height: 168,
                                  child: CupertinoDatePicker(
                                    mode: CupertinoDatePickerMode.time,
                                    initialDateTime: DateTime(
                                      2026,
                                      1,
                                      1,
                                      _hour,
                                      _minute,
                                    ),
                                    onDateTimeChanged: (dt) {
                                      setState(() {
                                        _hour = dt.hour;
                                        _minute = dt.minute;
                                      });
                                    },
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        _sep(palette),
                        _CleanSwitchRow(
                          icon: CupertinoIcons.alarm,
                          title: 'Urgent',
                          value: _isUrgent,
                          palette: palette,
                          onChanged: (v) {
                            AppleHaptics.light();
                            setState(() {
                              _isUrgent = v;
                              if (v && !_hasDate) {
                                _hasDate = true;
                                _hasTime = true;
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Text(
                      'Mark this reminder as urgent to set an alarm.',
                      style: AppleTypography.footnote(palette.labelSecondary),
                    ),
                  ),

                  // Compact List picker pill.
                  GestureDetector(
                    onTap: _pickList,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: palette.elevatedCard,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.list_bullet,
                            size: 19,
                            color: palette.labelSecondary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'List',
                            style: AppleTypography.body(palette.labelPrimary),
                          ),
                          const Spacer(),
                          Text(
                            selectedList.name,
                            style: AppleTypography.body(palette.labelSecondary),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            CupertinoIcons.chevron_up_chevron_down,
                            size: 14,
                            color: palette.labelTertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sep(ApplePalette palette) => Padding(
        padding: const EdgeInsets.only(left: 52),
        child: Container(
          height: ApplePalette.hairline,
          color: palette.separator.withValues(alpha: 0.7),
        ),
      );
}

class _CleanSwitchRow extends StatelessWidget {
  const _CleanSwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.palette,
    required this.onChanged,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ApplePalette palette;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 21, color: palette.labelSecondary),
            const SizedBox(width: 14),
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
                      style: AppleTypography.footnote(palette.blue),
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
