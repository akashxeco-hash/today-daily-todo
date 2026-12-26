import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';

import '../models/reminder_item.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';

/// Full-screen pitch-black Urgent Reminder Alarm screen matching Screenshot 4
/// with giant bold clock time, blue Snooze pill, and draggable `slide to stop`
/// slider with luminous blue thumb rim.
class UrgentAlarmScreen extends StatefulWidget {
  const UrgentAlarmScreen({
    super.key,
    required this.reminder,
    required this.onSnooze,
    required this.onStop,
  });

  final ReminderItem reminder;
  final VoidCallback onSnooze;
  final VoidCallback onStop;

  @override
  State<UrgentAlarmScreen> createState() => _UrgentAlarmScreenState();
}

class _UrgentAlarmScreenState extends State<UrgentAlarmScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideCtrl;
  bool _stopped = false;

  static const double _thumbSize = 62.0;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  String _formatClockTime(DateTime? due) {
    final dt = due ?? DateTime.now();
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h12:$m';
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    return CupertinoPageScaffold(
      backgroundColor: const Color(0xFF000000),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, bottomPad > 0 ? 16 : 30),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    CupertinoIcons.alarm_fill,
                    size: 20,
                    color: Color(0xFF8E8E93),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.reminder.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppleTypography.fontFamily,
                        fontSize: 21,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.4,
                        color: Color(0xFFB5B5BA),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _formatClockTime(widget.reminder.dueDate),
                style: const TextStyle(
                  fontFamily: AppleTypography.fontFamily,
                  fontSize: 96,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -3.2,
                  height: 1.0,
                  color: CupertinoColors.white,
                  fontFeatures: AppleTypography.tabular,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Reminders',
                style: TextStyle(
                  fontFamily: AppleTypography.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF8E8E93),
                ),
              ),
              const Spacer(flex: 3),

              // Large System Blue Snooze pill.
              SizedBox(
                width: double.infinity,
                height: 68,
                child: CupertinoButton(
                  color: const Color(0xFF0A84FF),
                  borderRadius: BorderRadius.circular(34),
                  onPressed: () {
                    AppleHaptics.medium();
                    widget.onSnooze();
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'Snooze',
                    style: TextStyle(
                      fontFamily: AppleTypography.fontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                      color: CupertinoColors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Interactive `slide to stop` glass pill slider.
              LayoutBuilder(
                builder: (context, constraints) {
                  final trackW = constraints.maxWidth;
                  final maxDrag = (trackW - _thumbSize - 10).clamp(1.0, 1000.0);

                  return Container(
                    height: 72,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1C1E),
                      borderRadius: BorderRadius.circular(36),
                      border: Border.all(
                        color: const Color(0x33FFFFFF),
                        width: 0.6,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _slideCtrl,
                          builder: (context, _) {
                            final opacity = (1.0 - (_slideCtrl.value / (maxDrag * 0.65)))
                                .clamp(0.0, 1.0);
                            return Opacity(
                              opacity: opacity,
                              child: const Text(
                                'slide to stop',
                                style: TextStyle(
                                  fontFamily: AppleTypography.fontFamily,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: -0.2,
                                  color: Color(0xFF98989D),
                                ),
                              ),
                            );
                          },
                        ),
                        AnimatedBuilder(
                          animation: _slideCtrl,
                          builder: (context, child) {
                            return Positioned(
                              left: _slideCtrl.value.clamp(0.0, maxDrag),
                              top: 0,
                              bottom: 0,
                              child: child!,
                            );
                          },
                          child: GestureDetector(
                            onHorizontalDragUpdate: (d) {
                              if (_stopped) return;
                              final next =
                                  (_slideCtrl.value + d.delta.dx).clamp(0.0, maxDrag);
                              _slideCtrl.value = next;
                            },
                            onHorizontalDragEnd: (d) {
                              if (_stopped) return;
                              if (_slideCtrl.value >= maxDrag * 0.78) {
                                _stopped = true;
                                AppleHaptics.medium();
                                widget.onStop();
                                Navigator.of(context).pop();
                              } else {
                                _slideCtrl.animateWith(
                                  SpringSimulation(
                                    AppleSprings.interactive,
                                    _slideCtrl.value,
                                    0.0,
                                    0.0,
                                  ),
                                );
                              }
                            },
                            child: Container(
                              width: _thumbSize,
                              height: _thumbSize,
                              decoration: BoxDecoration(
                                color: const Color(0xFF0E131A),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF4FB3FF),
                                  width: 1.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x802997FF),
                                    blurRadius: 16,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: CupertinoColors.white,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
