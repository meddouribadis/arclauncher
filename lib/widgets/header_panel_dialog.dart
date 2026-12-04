import 'dart:math' as math;

import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Geometry shared by every panel that opens from an element of the status
/// bar and hangs below the header. One source for the place, the width and
/// the height, so the panels have the same rectangle.
abstract final class HeaderPanel {
  /// Width of one column of the body.
  static const double columnWidth = 66;

  /// The narrowest panel, in columns.
  static const int minColumns = 6;

  /// Columns of a full panel. A panel that has no columns of its own is as
  /// wide.
  static const int fullColumns = 8;

  /// Height of the body of a full panel. A body is never shorter
  /// ([HeaderPanelBody]), so one panel takes the place of another without a
  /// jump.
  static const double bodyHeight = 290;

  /// Space between the edge of the panel and its content.
  static const double padding = 14;

  /// Width of the body with [columns] columns; never fewer than
  /// [minColumns].
  static double bodyWidth(int columns) =>
      columnWidth * math.max(minColumns, columns);

  /// The panel starts below the header bar (status bar + toolbar), so it
  /// never covers the header.
  static EdgeInsets inset(BuildContext context) => EdgeInsets.fromLTRB(
    12,
    MediaQuery.paddingOf(context).top + kToolbarHeight + 8,
    12,
    12,
  );
}

/// A panel under the header: [title], [body] and «Close». Everything fits the
/// screen without scrolling; «Close» is focused on open. BACK closes (HOME
/// closes it through the root navigator in FLauncher).
class HeaderPanelDialog extends StatelessWidget {
  const HeaderPanelDialog({
    super.key,
    required this.title,
    required this.columns,
    required this.body,
  });

  final String title;

  /// Width of the body in [HeaderPanel.columnWidth]s.
  final int columns;

  final Widget body;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final primary = Theme.of(context).colorScheme.primary;
    // No scrolling on a TV: the whole panel is scaled down to the screen
    // (MediaQuery size and text scale) instead of being cut or scrolled.
    return Dialog(
      insetPadding: HeaderPanel.inset(context),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(HeaderPanel.padding),
          child: SizedBox(
            width: HeaderPanel.bodyWidth(columns),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                body,
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  // One label for every panel: the same action keeps the same
                  // word.
                  child: TextButton(
                    autofocus: true,
                    onPressed: () => Navigator.pop(context),
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.focused)
                            ? primary.withValues(alpha: 0.25)
                            : null,
                      ),
                      side: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.focused)
                            ? BorderSide(color: primary, width: 2)
                            : null,
                      ),
                    ),
                    child: Text(l.close),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Body of the standard height: never shorter than [HeaderPanel.bodyHeight].
/// A taller child makes the panel taller instead of overflowing.
class HeaderPanelBody extends StatelessWidget {
  const HeaderPanelBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: HeaderPanel.bodyHeight),
    child: child,
  );
}
