import 'package:flutter/widgets.dart';

/// Inisial untuk avatar: huruf pertama dari maksimal dua kata pertama, huruf besar.
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  final first = words.first.characters.first;
  final second = words.length > 1 ? words[1].characters.first : '';
  return (first + second).toUpperCase();
}