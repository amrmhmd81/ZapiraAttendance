import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zapira_attendance/domain/models/attendance_vote.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/widgets/attendance_badge.dart';

void main() {
  Widget wrapWithLocale(Locale locale, Widget child) {
    return MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('AttendanceBadge renders Arabic حضر / محضرش labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithLocale(
        const Locale('ar'),
        const Column(
          children: [
            AttendanceBadge(status: AttendanceStatus.attending),
            AttendanceBadge(status: AttendanceStatus.absent),
            AttendanceBadge(status: AttendanceStatus.pending),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('حضر'), findsOneWidget);
    expect(find.text('محضرش'), findsOneWidget);
    expect(find.text('لم يصوت'), findsOneWidget);
  });

  testWidgets('AttendanceBadge renders English Attending / Absent labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithLocale(
        const Locale('en'),
        const Column(
          children: [
            AttendanceBadge(status: AttendanceStatus.attending),
            AttendanceBadge(status: AttendanceStatus.absent),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Attending'), findsOneWidget);
    expect(find.text('Absent'), findsOneWidget);
  });
}
