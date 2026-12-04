import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/clock_service.dart';
import 'package:arclauncher/widgets/header_panel_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Month calendar that opens from the date in the status bar. No network, no
/// navigation inside the panel. The panel is a [HeaderPanelDialog]: «Close»
/// is focused on open. BACK closes (HOME closes it through the root
/// navigator in FLauncher).
class CalendarDetailsDialog extends StatelessWidget {
  const CalendarDetailsDialog({super.key, this.now});

  /// Today: its month is shown, its day is highlighted. The date comes from
  /// the [ClockService], the same source as the status bar. A parameter, so
  /// that tests do not depend on the clock.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = now ?? context.watch<ClockService>().now;
    // The first day of the week comes with the locale: Sunday for English,
    // Monday for Spanish.
    // Material counts the days from Sunday (0), DateTime from Monday (1).
    final sundayBased = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final firstDayOfWeek = sundayBased == 0 ? DateTime.sunday : sundayBased;
    final locale = Localizations.localeOf(context).toString();
    return HeaderPanelDialog(
      title: AppLocalizations.of(context)!.calendar,
      columns: HeaderPanel.fullColumns,
      body: SizedBox(
        height: HeaderPanel.bodyHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The line of the month name is at least 32 px tall and gets
            // taller with large text.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  monthTitle(DateTime(today.year, today.month), locale),
                  style: theme.textTheme.headlineSmall,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                for (final name in weekDayNames(firstDayOfWeek, locale))
                  Expanded(
                    child: Center(
                      child: Text(name, style: theme.textTheme.titleSmall),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            // The weeks share the rest of the body: no month needs an empty
            // row, and the panel is the same size every month.
            for (final week in monthWeeks(
              DateTime(today.year, today.month),
              firstDayOfWeek: firstDayOfWeek,
            ))
              Expanded(
                child: Row(
                  children: [
                    for (final day in week)
                      Expanded(
                        child: day == null
                            ? const SizedBox.shrink()
                            : _DayCell(day: day, today: day == today.day),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Day numbers of the month of [month] (any day of it), week by week. A week
/// starts with [firstDayOfWeek] (DateTime.monday … DateTime.sunday). The days
/// before the first and after the last one are null.
List<List<int?>> monthWeeks(DateTime month, {required int firstDayOfWeek}) {
  final first = DateTime(month.year, month.month);
  final days = DateTime(month.year, month.month + 1, 0).day;
  final leading = (first.weekday - firstDayOfWeek) % 7;
  return [
    for (var start = 1 - leading; start <= days; start += 7)
      [
        for (var day = start; day < start + 7; day++)
          if (day < 1 || day > days) null else day,
      ],
  ];
}

/// Names of the week days, from [firstDayOfWeek], in the language of
/// [locale], starting with a capital letter.
List<String> weekDayNames(int firstDayOfWeek, String locale) => [
  // 2 November 2026 is a Monday.
  for (var i = 0; i < 7; i++)
    _capitalized(
      DateFormat.E(
        locale,
      ).format(DateTime(2026, 11, 1 + (firstDayOfWeek - 1 + i) % 7 + 1)),
    ),
];

/// Month and year in the language of [locale], starting with a capital
/// letter: «Diciembre de 2026», «December 2026».
String monthTitle(DateTime month, String locale) =>
    _capitalized(DateFormat.yMMMM(locale).format(month));

/// intl gives some names in lower case («lun», «diciembre» in Spanish). A
/// label of the panel starts with a capital letter.
String _capitalized(String name) =>
    name.isEmpty ? name : name[0].toUpperCase() + name.substring(1);

/// One day of the month. Today has a filled circle in the accent color.
class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.today});

  final int day;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.titleMedium!;
    final text = Text(
      '$day',
      style: today
          ? style.copyWith(fontWeight: FontWeight.w700, color: scheme.onPrimary)
          : style,
    );
    return Semantics(
      selected: today,
      child: Center(
        child: today
            ? Container(
                key: const Key('calendar_today'),
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
                child: text,
              )
            : SizedBox(height: 34, child: Center(child: text)),
      ),
    );
  }
}
