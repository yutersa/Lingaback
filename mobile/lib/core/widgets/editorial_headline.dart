import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';

final class const EditorialAccentHeadline({
  required final String prefix,
  required final String accentEntity,
  required final SemanticCluster cluster,
  final String suffix = '',
  final TextStyle? baseStyle,
  final TextAlign textAlign = TextAlign.start,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = baseStyle ?? AppTypography.h1;
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: prefix),
          TextSpan(
            text: accentEntity,
            style: style.copyWith(
              fontStyle: FontStyle.italic,
              color: cluster.accent,
            ),
          ),
          if (suffix.isNotEmpty) TextSpan(text: suffix),
        ],
      ),
      textAlign: textAlign,
    );
  }
}

final class const EditorialInvertedCardHeadline({
  required final String italicLine,
  required final String accentLine,
  required final SemanticCluster cluster,
  final TextStyle? baseStyle,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = baseStyle ?? AppTypography.h2;
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(
            text: '$italicLine\n',
            style: style.copyWith(fontStyle: FontStyle.italic),
          ),
          TextSpan(
            text: accentLine,
            style: style.copyWith(
              fontStyle: FontStyle.normal,
              color: cluster.accent,
            ),
          ),
        ],
      ),
    );
  }
}

final class const EditorialTwoToneHeadline({
  required final String primaryText,
  required final String secondaryText,
  final TextStyle? baseStyle,
  final TextAlign textAlign = TextAlign.start,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = baseStyle ?? AppTypography.h1;
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(
            text: primaryText,
            style: style.copyWith(color: AppColors.inkPrimary),
          ),
          TextSpan(
            text: '\n$secondaryText',
            style: style.copyWith(color: AppColors.inkMuted),
          ),
        ],
      ),
      textAlign: textAlign,
    );
  }
}

final class const EditorialRotatingSubtitleHeadline({
  required final String staticLine,
  required final List<String> rotatingLines,
  final Duration? period,
  final TextStyle? baseStyle,
  final TextAlign textAlign = TextAlign.center,
  super.key,
}) extends StatefulWidget {
  @override
  State<EditorialRotatingSubtitleHeadline> createState() =>
      _EditorialRotatingSubtitleHeadlineState();
}

final class _EditorialRotatingSubtitleHeadlineState()
    extends State<EditorialRotatingSubtitleHeadline> {
  Timer? _timer;
  int _index = 0;
  bool _disableAnimations = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_disableAnimations != disableAnimations || _timer == null) {
      _disableAnimations = disableAnimations;
      _syncTimer();
    }
  }

  @override
  void didUpdateWidget(covariant EditorialRotatingSubtitleHeadline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rotatingLines.isEmpty) {
      _index = 0;
    } else if (_index >= widget.rotatingLines.length) {
      _index = 0;
    }
    if (oldWidget.period != widget.period ||
        oldWidget.rotatingLines.length != widget.rotatingLines.length) {
      _syncTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;
    if (_disableAnimations) {
      return;
    }
    final period = widget.period;
    if (period != null && widget.rotatingLines.length > 1) {
      _timer = Timer.periodic(period, (_) {
        if (!mounted || widget.rotatingLines.length <= 1) {
          return;
        }
        setState(() {
          _index = (_index + 1) % widget.rotatingLines.length;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.baseStyle ?? AppTypography.h1;
    final crossAxisAlignment = switch (widget.textAlign) {
      TextAlign.start || TextAlign.left => CrossAxisAlignment.start,
      TextAlign.end || TextAlign.right => CrossAxisAlignment.end,
      _ => CrossAxisAlignment.center,
    };
    final alignment = switch (widget.textAlign) {
      TextAlign.start || TextAlign.left => Alignment.centerLeft,
      TextAlign.end || TextAlign.right => Alignment.centerRight,
      _ => Alignment.center,
    };
    final currentLine = widget.rotatingLines.isEmpty
        ? null
        : widget.rotatingLines[_index % widget.rotatingLines.length];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment,
          child: Text(
            widget.staticLine,
            maxLines: 1,
            softWrap: false,
            textAlign: widget.textAlign,
            style: style,
          ),
        ),
        if (currentLine != null)
          AnimatedSwitcher(
            duration: _disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 300),
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: alignment,
              children: [...previousChildren, ?currentChild],
            ),
            child: FittedBox(
              key: ValueKey<String>(currentLine),
              fit: BoxFit.scaleDown,
              alignment: alignment,
              child: Text(
                currentLine,
                maxLines: 1,
                softWrap: false,
                textAlign: widget.textAlign,
                style: style.copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          ),
      ],
    );
  }
}
