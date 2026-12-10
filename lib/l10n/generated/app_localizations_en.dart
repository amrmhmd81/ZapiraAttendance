// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ZapiraAttendance';

  @override
  String get appSubtitle => 'Know who\'s showing up to college tomorrow';

  @override
  String get welcomeTitle => 'Welcome to ZapiraAttendance';

  @override
  String get welcomeSubtitle =>
      'No sign-up needed — just enter your name and join your squad.';

  @override
  String get yourName => 'Your Name';

  @override
  String get yourNameHint => 'e.g. Amr, Omar, Salma';

  @override
  String get nameRequired => 'Please enter your name';

  @override
  String get nameTooShort => 'Name must be at least 2 characters';

  @override
  String get continueAsGuest => 'Continue';

  @override
  String get chooseAvatarColor => 'Pick your color';

  @override
  String get myGroups => 'My Gangs';

  @override
  String get createGroup => 'Create Gang';

  @override
  String get joinGroup => 'Join Gang';

  @override
  String get noGroupsTitle => 'No gangs yet';

  @override
  String get noGroupsSubtitle =>
      'Create a new gang for your college friends or join one with an invite code or link.';

  @override
  String get groupName => 'Gang Name';

  @override
  String get groupNameHint => 'e.g. CS 3rd Year Squad';

  @override
  String get groupDescription => 'College / Note (Optional)';

  @override
  String get groupDescriptionHint => 'e.g. Faculty of Engineering - Section 4';

  @override
  String get groupNameRequired => 'Please enter a gang name';

  @override
  String get inviteCode => 'Invite Code';

  @override
  String get inviteCodeHint => 'Enter 6-character code or paste link';

  @override
  String get inviteCodeInvalid =>
      'Invite code not found. Please check and try again.';

  @override
  String get optionalJoinMessage => 'Message for Admin (Optional)';

  @override
  String get optionalJoinMessageHint => 'e.g. Hey, it\'s Ahmed from Section 2!';

  @override
  String get sendJoinRequest => 'Request to Join';

  @override
  String get joinRequestSent =>
      'Join request sent! Waiting for the admin to approve.';

  @override
  String get alreadyMember => 'You are already a member of this gang!';

  @override
  String get pendingRequests => 'Pending Requests';

  @override
  String get waitingApproval => 'Waiting for admin approval';

  @override
  String get requestRejected => 'Request was declined';

  @override
  String get resubmitRequest => 'Request Again';

  @override
  String get cancelRequest => 'Cancel';

  @override
  String get tomorrowVoteTitle => 'Are you attending tomorrow?';

  @override
  String get tomorrowClasses => 'Tomorrow\'s Classes';

  @override
  String get noClassesTomorrow =>
      'No lectures or sections scheduled for tomorrow';

  @override
  String get voteAttending => 'I\'m Attending';

  @override
  String get voteAbsent => 'Not Attending';

  @override
  String get badgeAttended => 'Attending';

  @override
  String get badgeAbsent => 'Absent';

  @override
  String get badgePending => 'No Vote';

  @override
  String get votingClosed => 'Voting Closed';

  @override
  String get votingOpensHint => 'Voting is open 1 day before the class day';

  @override
  String votingCustomWindowHint(String window) {
    return 'Voting window: $window';
  }

  @override
  String get addOptionalNote => 'Add a short note (optional)';

  @override
  String get noteHint => 'e.g. Coming for the section only';

  @override
  String get saveVote => 'Save';

  @override
  String get tabOverview => 'Home';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabMembers => 'Gang';

  @override
  String get tabAdmin => 'Admin';

  @override
  String get calendarTitle => 'Attendance Calendar';

  @override
  String get lectureDayLegend => 'Lecture';

  @override
  String get sectionDayLegend => 'Section';

  @override
  String get bothDayLegend => 'Lecture & Section';

  @override
  String selectedDaySessions(String date) {
    return 'Classes on $date';
  }

  @override
  String get noSessionsOnDay => 'No lectures or sections on this day';

  @override
  String get attendanceListTitle => 'Squad Attendance';

  @override
  String get listViewTooltip => 'List View';

  @override
  String get gridViewTooltip => 'Grid View';

  @override
  String attendingCount(int count) {
    return '$count Attending';
  }

  @override
  String absentCount(int count) {
    return '$count Absent';
  }

  @override
  String pendingCount(int count) {
    return '$count Pending';
  }

  @override
  String get lecture => 'Lecture';

  @override
  String get section => 'Section';

  @override
  String get weekly => 'Weekly';

  @override
  String get oneTime => 'One-time';

  @override
  String get addSession => 'Add Class';

  @override
  String get editSession => 'Edit Class';

  @override
  String get deleteSession => 'Delete Class';

  @override
  String get sessionTitle => 'Class / Subject Name';

  @override
  String get sessionTitleHint => 'e.g. Data Structures';

  @override
  String get sessionType => 'Type';

  @override
  String get sessionLocation => 'Hall / Lab (Optional)';

  @override
  String get sessionLocationHint => 'e.g. Hall 3, Lab B';

  @override
  String get recurringWeekly => 'Repeats every week';

  @override
  String get dayOfWeek => 'Day of week';

  @override
  String get specificDate => 'Specific Date';

  @override
  String get startTime => 'Start Time';

  @override
  String get endTime => 'End Time';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get confirm => 'Confirm';

  @override
  String get membersTitle => 'Gang Members';

  @override
  String get adminBadge => 'Admin';

  @override
  String get memberBadge => 'Member';

  @override
  String get youBadge => 'You';

  @override
  String get kickMember => 'Kick';

  @override
  String kickMemberConfirm(String name) {
    return 'Remove $name from this gang?';
  }

  @override
  String get leaveGroup => 'Leave Gang';

  @override
  String leaveGroupConfirm(String name) {
    return 'Are you sure you want to leave $name?';
  }

  @override
  String get deleteGroup => 'Delete Gang';

  @override
  String deleteGroupConfirm(String name) {
    return 'Delete $name permanently for all members?';
  }

  @override
  String get joinRequestsTitle => 'Join Requests';

  @override
  String get noJoinRequests => 'No pending join requests';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Decline';

  @override
  String get shareInvite => 'Share Invite';

  @override
  String get copyCode => 'Copy Code';

  @override
  String get copyLink => 'Copy Link';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String get regenerateCode => 'New Code';

  @override
  String inviteShareMessage(String groupName, String code, String link) {
    return 'Join my gang \"$groupName\" on ZapiraAttendance!\nInvite Code: $code\nLink: $link';
  }

  @override
  String get adminSettingsTitle => 'Admin Controls';

  @override
  String get notificationSettings => 'Group Notification Time';

  @override
  String get notificationTimeDesc =>
      'Daily push notification sent to the gang before class days';

  @override
  String get votingRulesTitle => 'Voting Window Rules';

  @override
  String get votingModeDayBefore => 'Day before only (Default)';

  @override
  String get votingModeDaysBefore => 'Up to X days before';

  @override
  String get votingModeHoursBefore => 'X hours before class';

  @override
  String get votingModeAlwaysOpen => 'Always open until class day';

  @override
  String get votingWindowValueLabel => 'Number of days / hours';

  @override
  String get votingCutoffTime => 'Voting Cutoff Time';

  @override
  String get sendReminderNow => 'Send Push Reminder Now';

  @override
  String get reminderSentSuccess => 'Reminder queued for all gang members!';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get editProfile => 'Edit Guest Name';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get notificationsPermissionTitle => 'Push Notifications';

  @override
  String get enableNotifications => 'Enable Push Notifications';

  @override
  String get notificationsEnabled => 'Notifications Active';

  @override
  String get scheduleManagement => 'Lectures & Sections Schedule';

  @override
  String get noSessionsYet =>
      'No lectures or sections added yet. Tap + to add your timetable!';

  @override
  String get switchGroup => 'Switch Gang';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get mon => 'Monday';

  @override
  String get tue => 'Tuesday';

  @override
  String get wed => 'Wednesday';

  @override
  String get thu => 'Thursday';

  @override
  String get fri => 'Friday';

  @override
  String get sat => 'Saturday';

  @override
  String get sun => 'Sunday';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get yourVote => 'Your Vote';

  @override
  String get changeVote => 'Change Vote';

  @override
  String get voteSaved => 'Your attendance status has been updated!';

  @override
  String get votingNotOpenYet =>
      'Voting is only allowed within the admin\'s configured window.';

  @override
  String get invitePreviewTitle => 'You\'ve been invited!';

  @override
  String invitePreviewSubtitle(String groupName, String name) {
    return 'Request to join \"$groupName\" as $name';
  }

  @override
  String get linkDeviceTitle => 'Link Another Device';

  @override
  String get linkDeviceSubtitle =>
      'Use your same name, gangs, and notifications across phone and browser without duplicating your profile.';

  @override
  String get generateLinkCode => 'Generate Link Code';

  @override
  String get linkCodeReadyHint =>
      'Enter this code on your other device (valid for 10 min, single-use):';

  @override
  String get alreadyHaveDevice => 'Already using another device? Link it';

  @override
  String get enterLinkCode => 'Device Link Code';

  @override
  String get enterLinkCodeHint => 'Enter 6-character code or paste link';

  @override
  String get linkDeviceNow => 'Link This Device';

  @override
  String get linkCodeInvalid =>
      'Link code is invalid or expired. Please generate a new one.';

  @override
  String get deviceLinkedSuccess =>
      'Device linked! Your profile and gangs are synced.';

  @override
  String get openLinkCodeScreen => 'Enter code from another device';

  @override
  String shareLinkCodeMessage(String code, String link) {
    return 'Open ZapiraAttendance on your other device with this link code: $code\n$link';
  }

  @override
  String get dayOffTomorrowTitle => 'No classes tomorrow!';

  @override
  String get dayOffTomorrowSubtitle =>
      'There are no lectures or sections scheduled for tomorrow, so voting and reminders are paused.';

  @override
  String get noReminderNoClasses =>
      'Reminders are only sent when classes are scheduled for tomorrow.';

  @override
  String appUpdateAvailableTitle(String version) {
    return 'Update Available (v$version)';
  }

  @override
  String appUpdateCurrentVersion(String version) {
    return 'Current version: v$version';
  }

  @override
  String get appUpdateNow => 'Update Now';

  @override
  String get appUpdateLater => 'Later';

  @override
  String appUpdateDownloading(int percent) {
    return 'Downloading update... $percent%';
  }

  @override
  String get appUpdateInstalling => 'Opening installer...';

  @override
  String get appUpdateFailed => 'Couldn\'t download update. Please try again.';

  @override
  String get checkForUpdates => 'Check for Updates';

  @override
  String get appUpToDate => 'You\'re on the latest version!';

  @override
  String get appVersionTitle => 'App Updates';

  @override
  String get projectDiscussion => 'Project';

  @override
  String get midtermExam => 'Midterm';

  @override
  String get finalExam => 'Final Exam';

  @override
  String get selectSessionsToAttend => 'Pick which classes you\'ll attend';

  @override
  String get attendingAllSessions => 'All classes';

  @override
  String attendingSessionsCount(int count, int total) {
    return '$count/$total classes';
  }

  @override
  String get cancelForThisDay => 'Cancel today only';

  @override
  String cancelSessionDayConfirm(String title, String date) {
    return 'Cancel \"$title\" for $date only? The weekly schedule will stay intact.';
  }

  @override
  String get sessionCancelledForDay => 'Cancelled for this date only';

  @override
  String get cancelledDatesTitle => 'Cancelled dates';

  @override
  String get restoreDate => 'Restore';

  @override
  String get termSettingsTitle => 'Semester & Phases';

  @override
  String get termNameLabel => 'Semester Name';

  @override
  String get termNameHint => 'e.g. Fall 2026';

  @override
  String get termStartDate => 'Term Start';

  @override
  String get termEndDate => 'Weekly Classes End';

  @override
  String get notSet => 'Not set';

  @override
  String get pausedPeriodsTitle => 'Pause Weekly Classes';

  @override
  String get pausedPeriodsDesc =>
      'Temporarily pauses recurring lectures & sections (e.g. midterms or project discussions) while keeping dated special events active.';

  @override
  String get addPausedPeriod => 'Add Pause Period';

  @override
  String get pausePeriodLabel => 'Period Name';

  @override
  String get pausePeriodHint => 'e.g. Project Discussions';

  @override
  String pausedBanner(String label) {
    return 'Weekly classes paused: $label';
  }

  @override
  String get squadRanksTitle => 'Squad Ranks';

  @override
  String get rankBronze => 'Bronze';

  @override
  String get rankSilver => 'Silver';

  @override
  String get rankGold => 'Gold';

  @override
  String get rankPlatinum => 'Platinum';

  @override
  String get rankDiamond => 'Diamond';

  @override
  String streakDays(int count) {
    return '$count streak';
  }

  @override
  String attendedOutOf(int attended, int total) {
    return '$attended/$total days';
  }

  @override
  String get noClassDaysYet => 'No class days recorded yet in this term.';

  @override
  String get nudgeButton => 'Nudge';

  @override
  String nudgeSent(String name) {
    return 'Nudged $name!';
  }

  @override
  String get nudgeCooldown => 'Already nudged recently! Try again later.';

  @override
  String get recentActivityTitle => 'Recent Changes';

  @override
  String get activityVotedAttending => 'voted Attending';

  @override
  String get activityVotedAbsent => 'voted Absent';

  @override
  String get activityChangedToAttending => 'switched Absent → Attending';

  @override
  String get activityChangedToAbsent => 'switched Attending → Absent';

  @override
  String get forceUpdateRequiredNote =>
      'This update is required to continue using ZapiraAttendance.';
}
