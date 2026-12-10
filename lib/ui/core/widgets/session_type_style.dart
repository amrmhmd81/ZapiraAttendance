import 'package:flutter/material.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';

class SessionTypeStyle {
  SessionTypeStyle._();

  static Color colorOf(SessionType type) => switch (type) {
        SessionType.lecture => AppTheme.lectureColor,
        SessionType.section => AppTheme.sectionColor,
        SessionType.project => AppTheme.projectColor,
        SessionType.midterm => AppTheme.midtermColor,
        SessionType.finalExam => AppTheme.finalExamColor,
      };

  static IconData iconOf(SessionType type) => switch (type) {
        SessionType.lecture => Icons.menu_book_rounded,
        SessionType.section => Icons.science_rounded,
        SessionType.project => Icons.rocket_launch_rounded,
        SessionType.midterm => Icons.edit_document,
        SessionType.finalExam => Icons.school_rounded,
      };

  static String labelOf(SessionType type, AppLocalizations l10n) =>
      switch (type) {
        SessionType.lecture => l10n.lecture,
        SessionType.section => l10n.section,
        SessionType.project => l10n.projectDiscussion,
        SessionType.midterm => l10n.midtermExam,
        SessionType.finalExam => l10n.finalExam,
      };
}
