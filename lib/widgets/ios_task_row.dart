import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../models/task_item.dart';
import '../theme/ios_palette.dart';
import '../theme/ios_springs.dart';
import '../theme/ios_typography.dart';
import 'ios_checkbox.dart';

/// A single iOS Reminders-style task row supporting:
/// - Circular spring-animated checkbox
/// - Frictionless inline vertical text editing (Return creates next line)
/// - Elastic swipe-left red Delete action (snap reveal + full-swipe delete)
/// - Smooth height-collapse delete animation
/// - Crisp 0.5dp inset hairline separator
class IosTaskRow extends StatefulWidget {
  const IosTaskRow({
    super.key,
    required this.task,
    required this.isEditing,
    required this.focusRequestToken,
    required this.showBottomSeparator,
    required this.onToggleComplete,
    required this.onTextChanged,
    required this.onCommit,
    required this.onRequestFocus,
    required this.onBackspaceEmpty,
    required this.onDelete,
    this.isDragging = false,
    this.enableSwipe = true,
  });

  final TaskItem task;
  final bool isEditing;
  final int focusRequestToken;
  final bool showBottomSeparator;
  final VoidCallback onToggleComplete;
  final ValueChanged<String> onTextChanged;
  final void Function({required bool createNextAfter}) onCommit;
  final VoidCallback onRequestFocus;
  final VoidCallback onBackspaceEmpty;
  final VoidCallback onDelete;
  final bool isDragging;
  final bool enableSwipe;

  @override
  State<IosTaskRow> createState() => _IosTaskRowState();
}

class _IosTaskRowState extends State<IosTaskRow> with TickerProviderStateMixin {
  static const double _revealWidth = 84.0;
  static const double _fullSwipeThreshold = 168.0;

  late final TextEditingController _textController;
  late final FocusNode _focusNode;
  late final AnimationController _swipeController;
  late final AnimationController _collapseController;
  late final AnimationController _strikeController;

  bool _crossedFullSwipe = false;
  bool _isDeleting = false;
  bool _suppressBlurCommit = false;
  int _lastSeenFocusToken = -1;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.task.title);
    _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);
    _focusNode.addListener(_handleFocusChanged);

    _swipeController = AnimationController.unbounded(vsync: this, value: 0.0);
    _collapseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: 1.0,
    );
    _strikeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: widget.task.isCompleted ? 1.0 : 0.0,
    );

    if (widget.isEditing) {
      _lastSeenFocusToken = widget.focusRequestToken;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_focusNode.hasFocus) {
          _focusNode.requestFocus();
        }
      });
    }
  }

  @override
  void didUpdateWidget(IosTaskRow oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Keep text synchronized if model changed externally (e.g. undo/carry over).
    if (!_focusNode.hasFocus && _textController.text != widget.task.title) {
      _textController.text = widget.task.title;
    }

    if (oldWidget.task.isCompleted != widget.task.isCompleted) {
      if (widget.task.isCompleted) {
        _strikeController.forward();
      } else {
        _strikeController.reverse();
      }
    }

    if (widget.isEditing && widget.focusRequestToken != _lastSeenFocusToken) {
      _lastSeenFocusToken = widget.focusRequestToken;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_focusNode.hasFocus) {
          _focusNode.requestFocus();
          _textController.selection = TextSelection.collapsed(
            offset: _textController.text.length,
          );
        }
      });
    } else if (!widget.isEditing && _focusNode.hasFocus) {
      _suppressBlurCommit = true;
      _focusNode.unfocus();
      _suppressBlurCommit = false;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChanged);
    _focusNode.dispose();
    _textController.dispose();
    _swipeController.dispose();
    _collapseController.dispose();
    _strikeController.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _textController.text.isEmpty) {
      widget.onBackspaceEmpty();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handleFocusChanged() {
    if (_focusNode.hasFocus) {
      _snapSwipeTo(0.0);
      widget.onRequestFocus();
    } else if (!_suppressBlurCommit && !_isDeleting) {
      widget.onCommit(createNextAfter: false);
    }
  }

  void _handleTextChanged(String raw) {
    // Intercept embedded newlines emitted by certain Android soft keyboards
    // so Return always spawns the next vertical task line immediately.
    if (raw.contains('\n')) {
      final cleaned = raw.replaceAll('\n', '');
      _textController.value = TextEditingValue(
        text: cleaned,
        selection: TextSelection.collapsed(offset: cleaned.length),
      );
      widget.onTextChanged(cleaned);
      _suppressBlurCommit = true;
      widget.onCommit(createNextAfter: cleaned.trim().isNotEmpty);
      _suppressBlurCommit = false;
      return;
    }
    widget.onTextChanged(raw);
  }

  void _handleSubmitted(String value) {
    _suppressBlurCommit = true;
    widget.onCommit(createNextAfter: value.trim().isNotEmpty);
    _suppressBlurCommit = false;
  }

  // --- Elastic Swipe-Left Physics ---

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (!widget.enableSwipe || _isDeleting || _focusNode.hasFocus) return;
    final current = _swipeController.value;
    double next = current + details.delta.dx;

    // Gentle rubber-band resistance when pushing right past 0.
    if (next > 0) {
      next = current + details.delta.dx * 0.18;
    } else if (next < -_fullSwipeThreshold) {
      // Subtle elastic stretch past the full-swipe delete threshold.
      final excess = (-next) - _fullSwipeThreshold;
      next = -(_fullSwipeThreshold + excess * 0.42);
    }

    _swipeController.value = next;

    final nowCrossed = next <= -_fullSwipeThreshold;
    if (nowCrossed != _crossedFullSwipe) {
      _crossedFullSwipe = nowCrossed;
      IosHaptics.threshold();
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (!widget.enableSwipe || _isDeleting) return;
    final velocity = details.primaryVelocity ?? 0.0;
    final offset = _swipeController.value;

    if (offset <= -_fullSwipeThreshold || velocity < -1350) {
      _triggerDeleteAnimation();
      return;
    }

    if (offset < -_revealWidth * 0.45 || velocity < -300) {
      _snapSwipeTo(-_revealWidth, velocity: velocity / 400.0);
    } else {
      _snapSwipeTo(0.0, velocity: velocity / 400.0);
    }
    _crossedFullSwipe = false;
  }

  void _snapSwipeTo(double target, {double velocity = 0.0}) {
    _swipeController.animateWith(
      SpringSimulation(
        IosSprings.interactive,
        _swipeController.value,
        target,
        velocity,
      ),
    );
  }

  Future<void> _triggerDeleteAnimation() async {
    if (_isDeleting) return;
    _isDeleting = true;
    _suppressBlurCommit = true;
    if (_focusNode.hasFocus) {
      _focusNode.unfocus();
    }
    IosHaptics.bumpMedium();

    // Slide cleanly off the left edge while collapsing row height.
    final rowWidth = context.size?.width ?? 360.0;
    _swipeController.animateWith(
      SpringSimulation(
        IosSprings.snappy,
        _swipeController.value,
        -rowWidth,
        -3.5,
      ),
    );
    await _collapseController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 240),
      curve: IosSprings.smoothOut,
    );
    if (mounted) {
      widget.onDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = IosPalette.of(context);

    return SizeTransition(
      sizeFactor: CurvedAnimation(
        parent: _collapseController,
        curve: IosSprings.smoothOut,
      ),
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: _collapseController,
        child: ClipRect(
          child: Stack(
            children: [
              // Red iOS Delete action background revealed on swipe left.
              if (widget.enableSwipe)
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _swipeController,
                    builder: (context, _) {
                      final dx = _swipeController.value;
                      if (dx >= 0) return const SizedBox.shrink();
                      final width = (-dx).clamp(0.0, double.infinity);
                      final expanded = (-dx) >= _fullSwipeThreshold;

                      return Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _triggerDeleteAnimation,
                          child: Container(
                            width: width,
                            color: palette.destructive,
                            alignment: expanded
                                ? Alignment.centerLeft
                                : Alignment.center,
                            padding: EdgeInsets.only(
                              left: expanded ? 22 : 0,
                            ),
                            child: width > 56
                                ? _DeleteActionLabel(
                                    compact: width < 72,
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                      );
                    },
                  ),
                ),

              // Foreground sliding task row.
              AnimatedBuilder(
                animation: _swipeController,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(_swipeController.value, 0),
                    child: child,
                  );
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragUpdate: _onHorizontalDragUpdate,
                  onHorizontalDragEnd: _onHorizontalDragEnd,
                  onTap: () {
                    if (_swipeController.value < -10) {
                      _snapSwipeTo(0.0);
                      return;
                    }
                    if (!_focusNode.hasFocus) {
                      _focusNode.requestFocus();
                    }
                  },
                  child: ColoredBox(
                    color: widget.isDragging
                        ? palette.elevatedSurface
                        : palette.surface,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 50),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              IosCheckbox(
                                checked: widget.task.isCompleted,
                                semanticLabel: widget.task.title.isEmpty
                                    ? 'New task checkbox'
                                    : widget.task.title,
                                onChanged: () {
                                  if (_swipeController.value < -10) {
                                    _snapSwipeTo(0.0);
                                    return;
                                  }
                                  widget.onToggleComplete();
                                },
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: 12,
                                    bottom: 12,
                                    right: 16,
                                  ),
                                  child: _buildTaskTextEditor(palette),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.showBottomSeparator && !widget.isDragging)
                          Padding(
                            padding: const EdgeInsets.only(
                              left: IosPalette.textInset,
                            ),
                            child: Container(
                              height: IosPalette.hairlineWidth,
                              color: palette.separator,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaskTextEditor(IosPalette palette) {
    return AnimatedBuilder(
      animation: _strikeController,
      builder: (context, _) {
        final t = _strikeController.value;
        final textColor = Color.lerp(
          palette.labelPrimary,
          palette.labelSecondary,
          t,
        )!;
        final baseStyle = IosTypography.taskBody(textColor).copyWith(
          decoration: t > 0.38 ? TextDecoration.lineThrough : TextDecoration.none,
          decorationColor: palette.labelSecondary.withValues(alpha: t),
          decorationThickness: 1.5,
        );

        return CupertinoTextField(
          controller: _textController,
          focusNode: _focusNode,
          padding: EdgeInsets.zero,
          decoration: null,
          maxLines: null,
          minLines: 1,
          keyboardType: TextInputType.text,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          cursorColor: palette.accent,
          cursorWidth: 2.0,
          placeholder: 'Write a task…',
          placeholderStyle: IosTypography.taskBody(palette.labelTertiary),
          style: baseStyle,
          onChanged: _handleTextChanged,
          onSubmitted: _handleSubmitted,
        );
      },
    );
  }
}

class _DeleteActionLabel extends StatelessWidget {
  const _DeleteActionLabel({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          CupertinoIcons.trash_fill,
          size: 18,
          color: CupertinoColors.white,
        ),
        if (!compact) ...[
          const SizedBox(height: 2),
          Text(
            'Delete',
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: IosTypography.swipeAction(CupertinoColors.white)
                .copyWith(fontSize: 12),
          ),
        ],
      ],
    );
  }
}
