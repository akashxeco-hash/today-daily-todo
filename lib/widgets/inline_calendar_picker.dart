import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/date_formatters.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';

/// Authentic iOS graphical inline monthly calendar picker (pure Cupertino,
/// zero Material DatePicker).
class InlineCalendarPicker extends StatefulWidget {
  const InlineCalendarPicker({
    super.key,
    required this.selectedDate,
    required this.onSelected,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelected;

  @override
  State<InlineCalendarPicker> createState() => _InlineCalendarPickerState();
}

class _InlineCalendarPickerState extends State<InlineCalendarPicker> {
  static const List<String> _weekdays = [
    'SUN',
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
  ];

  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _visibleMonth = DateTime(widget.selectedDate.year, widget.selectedDate.month);
  }

  void _shiftMonth(int delta) {
    AppleHaptics.selection();
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final today = DateFormatters.dateOnly(DateTime.now());
    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final leadingBlanks = firstOfMonth.weekday % 7; // Sunday = 0
    final daysInMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Month title + prev/next arrows.
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  DateFormatters.monthYear(_visibleMonth),
                  style: AppleTypography.navTitle(palette.labelPrimary),
                ),
              ),
              const Spacer(),
              CupertinoButton(
                padding: const EdgeInsets.all(6),
                minimumSize: const Size.square(32),
                onPressed: () => _shiftMonth(-1),
                child: Icon(
                  CupertinoIcons.chevron_left,
                  size: 18,
                  color: palette.blue,
                ),
              ),
              CupertinoButton(
                padding: const EdgeInsets.all(6),
                minimumSize: const Size.square(32),
                onPressed: () => _shiftMonth(1),
                child: Icon(
                  CupertinoIcons.chevron_right,
                  size: 18,
                  color: palette.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Weekday header row.
          Row(
            children: [
              for (final w in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: AppleTypography.caption(palette.labelSecondary)
                          .copyWith(fontSize: 10.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          // Day grid.
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 2,
              childAspectRatio: 1.15,
            ),
            itemCount: totalCells,
            itemBuilder: (context, index) {
              final dayNum = index - leadingBlanks + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const SizedBox.shrink();
              }
              final cellDate = DateTime(_visibleMonth.year, _visibleMonth.month, dayNum);
              final isSelected = DateFormatters.isSameDay(cellDate, widget.selectedDate);
              final isToday = DateFormatters.isSameDay(cellDate, today);

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  AppleHaptics.selection();
                  widget.onSelected(cellDate);
                },
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: AppleSprings.smoothOut,
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? palette.blue
                          : (isToday
                              ? palette.blue.withValues(alpha: 0.14)
                              : const Color(0x00000000)),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$dayNum',
                      style: AppleTypography.subheadline(
                        isSelected
                            ? CupertinoColors.white
                            : (isToday ? palette.blue : palette.labelPrimary),
                      ).copyWith(
                        fontWeight: (isSelected || isToday)
                            ? FontWeight.w600
                            : FontWeight.w400,
                        fontFeatures: AppleTypography.tabular,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
