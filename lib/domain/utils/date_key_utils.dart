import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DateKeyUtils {
  DateKeyUtils._();

  static String toDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime fromDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return DateTime.now();
    return DateTime(
      int.tryParse(parts[0]) ?? DateTime.now().year,
      int.tryParse(parts[1]) ?? 1,
      int.tryParse(parts[2]) ?? 1,
    );
  }

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static DateTime tomorrow([DateTime? now]) {
    final base = dateOnly(now ?? DateTime.now());
    return base.add(const Duration(days: 1));
  }

  static String formatMinutes(int minutes, Locale locale) {
    final h = (minutes ~/ 60).clamp(0, 23);
    final m = (minutes % 60).clamp(0, 59);
    final dt = DateTime(2026, 1, 1, h, m);
    return DateFormat.jm(locale.languageCode).format(dt);
  }

  static String formatHourMinute(int hour, int minute, Locale locale) {
    return formatMinutes(hour * 60 + minute, locale);
  }

  static String formatReadableDate(DateTime date, Locale locale) {
    return DateFormat.yMMMEd(locale.languageCode).format(date);
  }

  static String extractInviteCode(String rawInput) {
    return _extractPathCode(rawInput, 'join');
  }

  static String extractLinkCode(String rawInput) {
    return _extractPathCode(rawInput, 'link');
  }

  static String _extractPathCode(String rawInput, String segment) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return '';

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final idx = uri.pathSegments.indexOf(segment);
      if (idx != -1 && idx + 1 < uri.pathSegments.length) {
        return uri.pathSegments[idx + 1].trim().toUpperCase();
      }
      if (uri.scheme == 'zapira' && uri.host == segment) {
        return uri.pathSegments.first.trim().toUpperCase();
      }
    }

    return trimmed.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
  }
}
