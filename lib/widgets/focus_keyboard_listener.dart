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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const longPressableKeys = [LogicalKeyboardKey.select, LogicalKeyboardKey.enter, LogicalKeyboardKey.gameButtonA];

class FocusKeyboardListener extends StatefulWidget {
  final Widget child;
  final KeyEventResult Function(LogicalKeyboardKey)? onPressed;
  final KeyEventResult Function(LogicalKeyboardKey)? onLongPress;

  FocusKeyboardListener({
    Key? key,
    required this.child,
    this.onPressed,
    this.onLongPress,
  }) : super(key: key);

  @override
  _FocusKeyboardListenerState createState() => _FocusKeyboardListenerState();
}

class _FocusKeyboardListenerState extends State<FocusKeyboardListener> {
  static const _androidLongPressFlag = 0x80;
  final _holdClock = Stopwatch();
  LogicalKeyboardKey? _heldKey;
  bool _reportedLongPress = false;

  void _resetHold() {
    _holdClock.stop();
    _holdClock.reset();
    _heldKey = null;
    _reportedLongPress = false;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onFocusChange: (focused) {
      if (!focused) _resetHold();
    },
    onKey: (_, event) {
      final key = event.logicalKey;
      if (!longPressableKeys.contains(key)) {
        return event is RawKeyDownEvent
            ? widget.onPressed?.call(key) ?? KeyEventResult.ignored
            : KeyEventResult.ignored;
      }
      if (event is RawKeyDownEvent) {
        if (_heldKey != key && !event.repeat) {
          _resetHold();
          _heldKey = key;
          _holdClock.start();
        }
        final data = event.data;
        if (_heldKey == key && data is RawKeyEventDataAndroid &&
            (data.flags & _androidLongPressFlag) != 0) {
          _reportedLongPress = true;
        }
        return KeyEventResult.handled;
      }
      if (event is RawKeyUpEvent && _heldKey == key) {
        final held = _reportedLongPress || _holdClock.elapsedMilliseconds >= 500;
        _resetHold();
        if (held) return widget.onLongPress?.call(key) ?? KeyEventResult.handled;
        return widget.onPressed?.call(key) ?? KeyEventResult.ignored;
      }
      return KeyEventResult.ignored;
    },
    child: widget.child,
  );
}
