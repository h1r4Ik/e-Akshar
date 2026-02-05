import 'package:flutter/material.dart';

/// Highlights the shortcut letter in text with a different color
/// Example: "Accounts Info" with shortcut "A" → highlights "A" in blue
Widget highlightShortcut(
  String text,
  String? shortcut, {
  TextStyle? baseStyle,
  TextStyle? highlightStyle,
}) {
  if (shortcut == null || shortcut.isEmpty) {
    return Text(text, style: baseStyle);
  }

  final shortcutUpper = shortcut.toUpperCase();
  final textUpper = text.toUpperCase();
  final int index = textUpper.indexOf(shortcutUpper);

  if (index == -1) {
    // Shortcut letter not found in text
    return Text(text, style: baseStyle);
  }

  return RichText(
    text: TextSpan(
      children: [
        // Text before shortcut
        if (index > 0)
          TextSpan(
            text: text.substring(0, index),
            style: baseStyle,
          ),
        // Highlighted shortcut letter
        TextSpan(
          text: text.substring(index, index + shortcutUpper.length),
          style: highlightStyle ??
              (baseStyle?.copyWith(
                color: const Color(0xFF8DC6FB),
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.underline,
              ) ??
                  const TextStyle(
                    color: Color(0xFF8DC6FB),
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                  )),
        ),
        // Text after shortcut
        if (index + shortcutUpper.length < text.length)
          TextSpan(
            text: text.substring(index + shortcutUpper.length),
            style: baseStyle,
          ),
      ],
    ),
  );
}

/// Alternative version: Uses a more subtle highlight (just bold, no underline)
Widget highlightShortcutBold(
  String text,
  String? shortcut, {
  TextStyle? baseStyle,
  Color? highlightColor,
}) {
  if (shortcut == null || shortcut.isEmpty) {
    return Text(text, style: baseStyle);
  }

  final shortcutUpper = shortcut.toUpperCase();
  final textUpper = text.toUpperCase();
  final int index = textUpper.indexOf(shortcutUpper);

  if (index == -1) {
    return Text(text, style: baseStyle);
  }

  return RichText(
    text: TextSpan(
      children: [
        if (index > 0)
          TextSpan(
            text: text.substring(0, index),
            style: baseStyle,
          ),
        TextSpan(
          text: text.substring(index, index + shortcutUpper.length),
          style: baseStyle?.copyWith(
                color: highlightColor ?? const Color(0xFF8DC6FB),
                fontWeight: FontWeight.bold,
              ) ??
              TextStyle(
                color: highlightColor ?? const Color(0xFF8DC6FB),
                fontWeight: FontWeight.bold,
              ),
        ),
        if (index + shortcutUpper.length < text.length)
          TextSpan(
            text: text.substring(index + shortcutUpper.length),
            style: baseStyle,
          ),
      ],
    ),
  );
}

/// For multi-letter shortcuts (e.g., "Ctrl+A")
Widget highlightMultipleLetters(
  String text,
  List<String>? shortcuts, {
  TextStyle? baseStyle,
  Color? highlightColor,
}) {
  if (shortcuts == null || shortcuts.isEmpty) {
    return Text(text, style: baseStyle);
  }

  final List<int> highlightIndices = [];
  final textUpper = text.toUpperCase();

  for (final shortcut in shortcuts) {
    final shortcutUpper = shortcut.toUpperCase();
    final index = textUpper.indexOf(shortcutUpper);
    if (index != -1) {
      for (int i = 0; i < shortcutUpper.length; i++) {
        highlightIndices.add(index + i);
      }
    }
  }

  return RichText(
    text: TextSpan(
      children: List.generate(
        text.length,
        (i) => TextSpan(
          text: text[i],
          style: highlightIndices.contains(i)
              ? baseStyle?.copyWith(
                    color: highlightColor ?? const Color(0xFF8DC6FB),
                    fontWeight: FontWeight.bold,
                  ) ??
                  TextStyle(
                    color: highlightColor ?? const Color(0xFF8DC6FB),
                    fontWeight: FontWeight.bold,
                  )
              : baseStyle,
        ),
      ),
    ),
  );
}
