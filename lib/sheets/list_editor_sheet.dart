import 'package:cupertino_ui/cupertino_ui.dart';

import '../models/reminder_list.dart';
import '../theme/apple_icons.dart';
import '../theme/apple_palette.dart';
import '../theme/apple_springs.dart';
import '../theme/apple_typography.dart';
import '../widgets/list_icon_badge.dart';

/// Opens the iOS Add / Edit List sheet with glowing preview badge, centered
/// bold rounded title input, 12 Apple color swatches, and 28 SF-style icons.
Future<void> showListEditorSheet({
  required BuildContext context,
  ReminderList? existing,
  required Future<void> Function({
    required String name,
    required String colorKey,
    required String iconKey,
  }) onSave,
}) {
  return showCupertinoModalPopup<void>(
    context: context,
    barrierColor: const Color(0x66000000),
    builder: (ctx) => _ListEditorSheet(existing: existing, onSave: onSave),
  );
}

class _ListEditorSheet extends StatefulWidget {
  const _ListEditorSheet({
    required this.existing,
    required this.onSave,
  });

  final ReminderList? existing;
  final Future<void> Function({
    required String name,
    required String colorKey,
    required String iconKey,
  }) onSave;

  @override
  State<_ListEditorSheet> createState() => _ListEditorSheetState();
}

class _ListEditorSheetState extends State<_ListEditorSheet> {
  late final TextEditingController _nameCtrl;
  late String _colorKey;
  late String _iconKey;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _colorKey = widget.existing?.colorKey ?? 'blue';
    _iconKey = widget.existing?.iconKey ?? 'list';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  bool get _canSave => _nameCtrl.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final palette = ApplePalette.of(context);
    final selectedColor = ApplePalette.swatchColor(_colorKey, palette.isDark);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.90;

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: palette.groupedCanvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Column(
        children: [
          // Sheet grabber.
          const SizedBox(height: 8),
          Container(
            width: 38,
            height: 4.5,
            decoration: BoxDecoration(
              color: palette.grabber,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          // Nav header: Cancel | New List / List Info | Done.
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
                      widget.existing == null ? 'New List' : 'List Info',
                      style: AppleTypography.navTitle(palette.labelPrimary),
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  onPressed: _canSave
                      ? () async {
                          AppleHaptics.light();
                          final nav = Navigator.of(context);
                          await widget.onSave(
                            name: _nameCtrl.text.trim(),
                            colorKey: _colorKey,
                            iconKey: _iconKey,
                          );
                          if (mounted) nav.pop();
                        }
                      : null,
                  child: Text(
                    'Done',
                    style: AppleTypography.navTitle(
                      _canSave ? palette.blue : palette.labelTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: AppleSprings.scrollPhysics,
              padding: EdgeInsets.fromLTRB(16, 10, 16, bottomInset + 32),
              child: Column(
                children: [
                  // Preview card with glowing large circular badge + centered name field.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
                    decoration: ShapeDecoration(
                      color: palette.elevatedCard,
                      shape: ApplePalette.squircle(),
                    ),
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: AppleSprings.smoothOut,
                          child: ListIconBadge.forCustom(
                            colorKey: _colorKey,
                            iconKey: _iconKey,
                            isDark: palette.isDark,
                            size: 86,
                            glow: true,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          decoration: BoxDecoration(
                            color: palette.searchFill,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: CupertinoTextField(
                            controller: _nameCtrl,
                            autofocus: widget.existing == null,
                            textAlign: TextAlign.center,
                            textCapitalization: TextCapitalization.words,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            decoration: null,
                            placeholder: 'List Name',
                            placeholderStyle:
                                AppleTypography.sectionTitle(palette.labelTertiary),
                            style: AppleTypography.sectionTitle(selectedColor),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 12 Apple Color Swatches.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: ShapeDecoration(
                      color: palette.elevatedCard,
                      shape: ApplePalette.squircle(),
                    ),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 6,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 10,
                      ),
                      itemCount: ApplePalette.swatches.length,
                      itemBuilder: (context, index) {
                        final swatch = ApplePalette.swatches[index];
                        final color = swatch.resolve(palette.isDark);
                        final selected = swatch.key == _colorKey;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            AppleHaptics.selection();
                            setState(() => _colorKey = swatch.key);
                          },
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 44,
                              height: 44,
                              padding: EdgeInsets.all(selected ? 3 : 0),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: selected
                                    ? Border.all(
                                        color: palette.labelTertiary,
                                        width: 2.5,
                                      )
                                    : null,
                              ),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 28 SF-Symbol-equivalent Icons Grid.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: ShapeDecoration(
                      color: palette.elevatedCard,
                      shape: ApplePalette.squircle(),
                    ),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 6,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 10,
                      ),
                      itemCount: AppleIcons.listIcons.length,
                      itemBuilder: (context, index) {
                        final opt = AppleIcons.listIcons[index];
                        final selected = opt.key == _iconKey;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            AppleHaptics.selection();
                            setState(() => _iconKey = opt.key);
                          },
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 44,
                              height: 44,
                              padding: EdgeInsets.all(selected ? 3 : 0),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: selected
                                    ? Border.all(
                                        color: palette.labelTertiary,
                                        width: 2.5,
                                      )
                                    : null,
                              ),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: palette.pillFill,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  opt.icon,
                                  size: 20,
                                  color: palette.labelPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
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
}
