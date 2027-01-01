import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/screensaver_widget_style.dart';

Future<WidgetPlacementSettings?> editWidgetPlacement(
  BuildContext context, {
  required WidgetPlacementSettings current,
  required Alignment alignment,
  required ({int min, int max, String unit}) widthRange,
  required ({int min, int max, String unit}) heightRange,
  ValueChanged<WidgetPlacementSettings>? onPreview,
  Widget Function(WidgetPlacementSettings)? preview,
}) async {
  const panelOpacityKey = 'arc_widget_editor_panel_opacity';
  const minimumPanelOpacity = 35;
  final preferences = await SharedPreferences.getInstance();
  if (!context.mounted) return null;
  final savedPanelOpacity = (preferences.getInt(panelOpacityKey) ?? 100)
      .clamp(minimumPanelOpacity, 100);
  var panelOpacity = savedPanelOpacity;
  var draft = current;
  var previewOnly = false;
  final result = await showDialog<WidgetPlacementSettings>(
    context: context,
    barrierColor: Colors.transparent,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) {
        void update({
          int? horizontal,
          int? vertical,
          WidgetContentAlignment? contentAlignment,
          int? contentOpacity,
          int? backgroundOpacity,
          int? wallpaperBlend,
          int? width,
          int? height,
          String? weatherUnits,
        }) {
          refresh(() {
            draft = (
              horizontal: horizontal ?? draft.horizontal,
              vertical: vertical ?? draft.vertical,
              contentAlignment: contentAlignment ?? draft.contentAlignment,
              contentOpacity: contentOpacity ?? draft.contentOpacity,
              backgroundOpacity: backgroundOpacity ?? draft.backgroundOpacity,
              wallpaperBlend: wallpaperBlend ?? draft.wallpaperBlend,
              width: width ?? draft.width,
              height: height ?? draft.height,
              weatherUnits: weatherUnits ?? draft.weatherUnits,
            );
          });
          onPreview?.call(draft);
        }

        Widget axis(
          String title,
          int value,
          ValueChanged<double> change, {
          bool autofocus = false,
          int max = 100,
          String? valueLabel,
        }) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$title · ${valueLabel ?? '$value%'}'),
            Slider(
              autofocus: autofocus,
              value: value.toDouble(),
              max: max.toDouble(),
              divisions: max,
              label: valueLabel ?? '$value%',
              onChanged: change,
            ),
          ],
        );

        Widget dimension(
          String title,
          int value,
          ({int min, int max, String unit}) range,
          ValueChanged<int> change,
        ) {
          final steps = range.max - range.min + 1;
          return axis(
            title,
            value == 0 ? 0 : (value - range.min + 1).clamp(1, steps),
            (step) => change(step == 0 ? 0 : step.round() + range.min - 1),
            max: steps,
            valueLabel: value == 0 ? 'Automatic' : '$value${range.unit}',
          );
        }

        final Widget dialog = previewOnly
            ? Align(
                alignment: alignment,
                child: SafeArea(
                  minimum: const EdgeInsets.all(24),
                  child: FilledButton(
                    autofocus: true,
                    onPressed: () => refresh(() => previewOnly = false),
                    child: const Text('Back to controls'),
                  ),
                ),
              )
            : AlertDialog(
                alignment: alignment,
                backgroundColor: (Theme.of(context).dialogTheme.backgroundColor ??
                        Theme.of(context).colorScheme.surfaceContainerHigh)
                    .withValues(alpha: panelOpacity / 100),
                surfaceTintColor: Colors.transparent,
                title: const Text('Position and appearance'),
                content: SizedBox(
                  width: 680,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (draft.weatherUnits case final units?)
                          axis(
                            'Weather units',
                            units == 'Fahrenheit' ? 1 : 0,
                            (value) => update(weatherUnits: value == 1 ? 'Fahrenheit' : 'Celsius'),
                            max: 1,
                            valueLabel: units == 'Fahrenheit' ? '°F' : '°C',
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  axis(
                                    'Horizontal position',
                                    draft.horizontal,
                                    (value) =>
                                        update(horizontal: value.round()),
                                    autofocus: true,
                                  ),
                                  axis(
                                    'Vertical position',
                                    draft.vertical,
                                    (value) => update(vertical: value.round()),
                                  ),
                                  axis(
                                    'Wallpaper color blend',
                                    draft.wallpaperBlend,
                                    (value) =>
                                        update(wallpaperBlend: value.round()),
                                  ),
                                  axis(
                                    'Panel opacity',
                                    panelOpacity - minimumPanelOpacity,
                                    (value) => refresh(() => panelOpacity =
                                        value.round() + minimumPanelOpacity),
                                    max: 100 - minimumPanelOpacity,
                                    valueLabel: '$panelOpacity%',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: Column(
                                children: [
                                  dimension(
                                    'Width',
                                    draft.width,
                                    widthRange,
                                    (value) => update(width: value),
                                  ),
                                  dimension(
                                    'Height',
                                    draft.height,
                                    heightRange,
                                    (value) => update(height: value),
                                  ),
                                  axis(
                                    'Content opacity',
                                    draft.contentOpacity,
                                    (value) =>
                                        update(contentOpacity: value.round()),
                                  ),
                                  axis(
                                    'Background opacity',
                                    draft.backgroundOpacity,
                                    (value) => update(
                                      backgroundOpacity: value.round(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text('Content alignment'),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final value in WidgetContentAlignment.values)
                              ChoiceChip(
                                label: Text(value.label),
                                selected: draft.contentAlignment == value,
                                onSelected: (_) =>
                                    update(contentAlignment: value),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => refresh(() => previewOnly = true),
                    child: const Text('Full-screen preview'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, draft),
                    child: const Text('Apply'),
                  ),
                ],
              );
        if (preview == null) return dialog;
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: ExcludeFocus(
                child: ExcludeSemantics(child: preview(draft)),
              ),
            ),
            dialog,
          ],
        );
      },
    ),
  );
  if (result != null && panelOpacity != savedPanelOpacity) {
    await preferences.setInt(panelOpacityKey, panelOpacity);
  }
  return result;
}

Future<int?> editWidgetDimension(
  BuildContext context, {
  required String title,
  required String unit,
  required int current,
  required int suggested,
  required int minimum,
  required int maximum,
  String? automaticLabel = 'Use size preset',
  String Function(int)? format,
  int? divisions,
  ValueChanged<int>? onPreview,
  Widget Function(BuildContext, int)? preview,
  Alignment alignment = Alignment.center,
}) {
  var value = (automaticLabel != null && current == 0 ? suggested : current)
      .clamp(minimum, maximum);
  var adjusted = automaticLabel == null || current != 0;
  return showDialog<int>(
    context: context,
    barrierColor: onPreview != null || preview != null
        ? Colors.transparent
        : null,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) {
        final label = adjusted
            ? format?.call(value) ?? '$value$unit'
            : automaticLabel!;
        final dialog = AlertDialog(
          alignment: alignment,
          title: Text(title),
          content: SizedBox(
            width: 390,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTickMarkColor: Colors.transparent,
                    inactiveTickMarkColor: Colors.transparent,
                  ),
                  child: Slider(
                    autofocus: true,
                    min: minimum.toDouble(),
                    max: maximum.toDouble(),
                    divisions: divisions ?? maximum - minimum,
                    value: value.toDouble(),
                    label: label,
                    semanticFormatterCallback: (value) =>
                        format?.call(value.round()) ?? '${value.round()}$unit',
                    onChanged: (next) {
                      refresh(() {
                        adjusted = true;
                        value = next.round();
                      });
                      onPreview?.call(value);
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (automaticLabel != null) TextButton(
              onPressed: () {
                refresh(() {
                  adjusted = false;
                  value = suggested.clamp(minimum, maximum);
                });
                onPreview?.call(0);
              },
              child: Text(automaticLabel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, adjusted ? value : 0),
              child: const Text('Apply'),
            ),
          ],
        );
        return preview == null
            ? dialog
            : Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(
                    child: ExcludeFocus(
                      child: ExcludeSemantics(
                        child: preview(context, adjusted ? value : 0),
                      ),
                    ),
                  ),
                  dialog,
                ],
              );
      },
    ),
  );
}

Future<T?> editWidgetChoice<T extends Object>(
  BuildContext context, {
  required String title,
  required T current,
  required List<T> choices,
  required String Function(T) label,
  ValueChanged<T>? onPreview,
  Widget Function(BuildContext, T)? preview,
  Alignment alignment = Alignment.center,
}) async {
  final allowed = choices.contains(current) ? choices : [current, ...choices];
  final index = await editWidgetDimension(
    context,
    title: title,
    unit: '',
    current: allowed.indexOf(current),
    suggested: 0,
    minimum: 0,
    maximum: allowed.length - 1,
    automaticLabel: null,
    format: (index) => label(allowed[index]),
    alignment: alignment,
    onPreview: onPreview == null ? null : (index) => onPreview(allowed[index]),
    preview: preview == null ? null : (context, index) => preview(context, allowed[index]),
  );
  return index == null ? null : allowed[index];
}
