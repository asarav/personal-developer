import 'package:flutter/material.dart';
import '../utils/constants.dart';

class TypewriterText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration charDuration;
  final VoidCallback? onComplete;

  const TypewriterText(
    this.text, {
    super.key,
    this.style,
    this.charDuration = typewriterCharDuration,
    this.onComplete,
  });

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> {
  late int _displayedChars;

  @override
  void initState() {
    super.initState();
    _displayedChars = 0;
    _startTypewriter();
  }

  void _startTypewriter() {
    Future.delayed(widget.charDuration, () {
      if (mounted && _displayedChars < widget.text.length) {
        setState(() {
          _displayedChars++;
        });
        _startTypewriter();
      } else if (mounted && _displayedChars >= widget.text.length) {
        widget.onComplete?.call();
      }
    });
  }

  @override
  void didUpdateWidget(TypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _displayedChars = 0;
      _startTypewriter();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      widget.text.substring(0, _displayedChars),
      style: widget.style,
    );
  }
}
