/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:io';

import 'package:arclauncher/providers/clock_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'animated_character.dart';

class DateTimeWidget extends StatefulWidget {
  final Duration?   updateInterval;
  final String      _dateTimeFormatString;
  final TextStyle?  textStyle;
  final bool        animate;

  const DateTimeWidget(String dateTimeFormatString, {
    super.key,
    this.updateInterval,
    this.textStyle,
    this.animate = false,
  }) :
      _dateTimeFormatString = dateTimeFormatString;

  @override
  State<DateTimeWidget> createState() => _DateTimeWidgetState();
}

class _DateTimeWidgetState extends State<DateTimeWidget>
    with WidgetsBindingObserver {
  late DateFormat _dateFormat;
  late Duration _interval;
  late ClockService _clock;
  late DateTime _now;
  late String _formattedNow;

  @override
  void initState() {
    super.initState();

    _dateFormat = DateFormat(widget._dateTimeFormatString, Platform.localeName);
    _interval = widget.updateInterval ?? _defaultInterval();
    _clock = context.read<ClockService>();
    _now = _clock.now;
    _formattedNow = _dateFormat.format(_now);
    _clock.subscribe(_interval);
    _clock.addListener(_onClockChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  /// Returns 1-second interval if format contains seconds, otherwise 1-minute.
  Duration _defaultInterval() {
    final fmt = widget._dateTimeFormatString;
    return (fmt.contains('s') || fmt.contains('S'))
        ? const Duration(seconds: 1)
        : const Duration(minutes: 1);
  }

  @override
  void didUpdateWidget(DateTimeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update format if it changed
    if (oldWidget._dateTimeFormatString != widget._dateTimeFormatString) {
      _dateFormat = DateFormat(widget._dateTimeFormatString, Platform.localeName);
      setState(() {
        _now = _clock.now;
        _formattedNow = _dateFormat.format(_now);
      });
    }
    if (oldWidget.updateInterval != widget.updateInterval) {
      _clock.unsubscribe(_interval);
      _interval = widget.updateInterval ?? _defaultInterval();
      _clock.subscribe(_interval);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.unsubscribe(_interval);
    _clock.removeListener(_onClockChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pick up system time changes that happened while backgrounded (NTP sync
    // with the launcher behind another app).
    if (state == AppLifecycleState.resumed) {
      _clock.refresh();
    }
  }

  void _onClockChanged() {
    // Skip rebuilds when the formatted text is unchanged (e.g. second-level
    // refreshes for a minute-level format).
    final formatted = _dateFormat.format(_clock.now);
    if (formatted == _formattedNow) return;
    setState(() {
      _now = _clock.now;
      _formattedNow = formatted;
    });
  }

  @override
  Widget build(BuildContext context) {
    final formattedText = _dateFormat.format(_now);
    
    if (widget.animate) {
      return AnimatedTimeDisplay(
        displayText: formattedText,
        textStyle: widget.textStyle,
      );
    }
    
    return Text(formattedText, style: widget.textStyle);
  }
}
