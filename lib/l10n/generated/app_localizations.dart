import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'ZapiraAttendance'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Know who\'s showing up to college tomorrow'**
  String get appSubtitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to ZapiraAttendance'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No sign-up needed — just enter your name and join your squad.'**
  String get welcomeSubtitle;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your Name'**
  String get yourName;

  /// No description provided for @yourNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Amr, Omar, Salma'**
  String get yourNameHint;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name'**
  String get nameRequired;

  /// No description provided for @nameTooShort.
  ///
  /// In en, this message translates to:
  /// **'Name must be at least 2 characters'**
  String get nameTooShort;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAsGuest;

  /// No description provided for @chooseAvatarColor.
  ///
  /// In en, this message translates to:
  /// **'Pick your color'**
  String get chooseAvatarColor;

  /// No description provided for @myGroups.
  ///
  /// In en, this message translates to:
  /// **'My Gangs'**
  String get myGroups;

  /// No description provided for @createGroup.
  ///
  /// In en, this message translates to:
  /// **'Create Gang'**
  String get createGroup;

  /// No description provided for @joinGroup.
  ///
  /// In en, this message translates to:
  /// **'Join Gang'**
  String get joinGroup;

  /// No description provided for @noGroupsTitle.
  ///
  /// In en, this message translates to:
  /// **'No gangs yet'**
  String get noGroupsTitle;

  /// No description provided for @noGroupsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new gang for your college friends or join one with an invite code or link.'**
  String get noGroupsSubtitle;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Gang Name'**
  String get groupName;

  /// No description provided for @groupNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. CS 3rd Year Squad'**
  String get groupNameHint;

  /// No description provided for @groupDescription.
  ///
  /// In en, this message translates to:
  /// **'College / Note (Optional)'**
  String get groupDescription;

  /// No description provided for @groupDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Faculty of Engineering - Section 4'**
  String get groupDescriptionHint;

  /// No description provided for @groupNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a gang name'**
  String get groupNameRequired;

  /// No description provided for @inviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invite Code'**
  String get inviteCode;

  /// No description provided for @inviteCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter 6-character code or paste link'**
  String get inviteCodeHint;

  /// No description provided for @inviteCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invite code not found. Please check and try again.'**
  String get inviteCodeInvalid;

  /// No description provided for @optionalJoinMessage.
  ///
  /// In en, this message translates to:
  /// **'Message for Admin (Optional)'**
  String get optionalJoinMessage;

  /// No description provided for @optionalJoinMessageHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Hey, it\'s Ahmed from Section 2!'**
  String get optionalJoinMessageHint;

  /// No description provided for @sendJoinRequest.
  ///
  /// In en, this message translates to:
  /// **'Request to Join'**
  String get sendJoinRequest;

  /// No description provided for @joinRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Join request sent! Waiting for the admin to approve.'**
  String get joinRequestSent;

  /// No description provided for @alreadyMember.
  ///
  /// In en, this message translates to:
  /// **'You are already a member of this gang!'**
  String get alreadyMember;

  /// No description provided for @pendingRequests.
  ///
  /// In en, this message translates to:
  /// **'Pending Requests'**
  String get pendingRequests;

  /// No description provided for @waitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for admin approval'**
  String get waitingApproval;

  /// No description provided for @requestRejected.
  ///
  /// In en, this message translates to:
  /// **'Request was declined'**
  String get requestRejected;

  /// No description provided for @resubmitRequest.
  ///
  /// In en, this message translates to:
  /// **'Request Again'**
  String get resubmitRequest;

  /// No description provided for @cancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelRequest;

  /// No description provided for @tomorrowVoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Are you attending tomorrow?'**
  String get tomorrowVoteTitle;

  /// No description provided for @tomorrowClasses.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow\'s Classes'**
  String get tomorrowClasses;

  /// No description provided for @noClassesTomorrow.
  ///
  /// In en, this message translates to:
  /// **'No lectures or sections scheduled for tomorrow'**
  String get noClassesTomorrow;

  /// No description provided for @voteAttending.
  ///
  /// In en, this message translates to:
  /// **'I\'m Attending'**
  String get voteAttending;

  /// No description provided for @voteAbsent.
  ///
  /// In en, this message translates to:
  /// **'Not Attending'**
  String get voteAbsent;

  /// No description provided for @badgeAttended.
  ///
  /// In en, this message translates to:
  /// **'Attending'**
  String get badgeAttended;

  /// No description provided for @badgeAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get badgeAbsent;

  /// No description provided for @badgePending.
  ///
  /// In en, this message translates to:
  /// **'No Vote'**
  String get badgePending;

  /// No description provided for @votingClosed.
  ///
  /// In en, this message translates to:
  /// **'Voting Closed'**
  String get votingClosed;

  /// No description provided for @votingOpensHint.
  ///
  /// In en, this message translates to:
  /// **'Voting is open 1 day before the class day'**
  String get votingOpensHint;

  /// No description provided for @votingCustomWindowHint.
  ///
  /// In en, this message translates to:
  /// **'Voting window: {window}'**
  String votingCustomWindowHint(String window);

  /// No description provided for @addOptionalNote.
  ///
  /// In en, this message translates to:
  /// **'Add a short note (optional)'**
  String get addOptionalNote;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Coming for the section only'**
  String get noteHint;

  /// No description provided for @saveVote.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveVote;

  /// No description provided for @tabOverview.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabOverview;

  /// No description provided for @tabCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get tabCalendar;

  /// No description provided for @tabMembers.
  ///
  /// In en, this message translates to:
  /// **'Gang'**
  String get tabMembers;

  /// No description provided for @tabAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get tabAdmin;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance Calendar'**
  String get calendarTitle;

  /// No description provided for @lectureDayLegend.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get lectureDayLegend;

  /// No description provided for @sectionDayLegend.
  ///
  /// In en, this message translates to:
  /// **'Section'**
  String get sectionDayLegend;

  /// No description provided for @bothDayLegend.
  ///
  /// In en, this message translates to:
  /// **'Lecture & Section'**
  String get bothDayLegend;

  /// No description provided for @selectedDaySessions.
  ///
  /// In en, this message translates to:
  /// **'Classes on {date}'**
  String selectedDaySessions(String date);

  /// No description provided for @noSessionsOnDay.
  ///
  /// In en, this message translates to:
  /// **'No lectures or sections on this day'**
  String get noSessionsOnDay;

  /// No description provided for @attendanceListTitle.
  ///
  /// In en, this message translates to:
  /// **'Squad Attendance'**
  String get attendanceListTitle;

  /// No description provided for @listViewTooltip.
  ///
  /// In en, this message translates to:
  /// **'List View'**
  String get listViewTooltip;

  /// No description provided for @gridViewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Grid View'**
  String get gridViewTooltip;

  /// No description provided for @attendingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Attending'**
  String attendingCount(int count);

  /// No description provided for @absentCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Absent'**
  String absentCount(int count);

  /// No description provided for @pendingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Pending'**
  String pendingCount(int count);

  /// No description provided for @lecture.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get lecture;

  /// No description provided for @section.
  ///
  /// In en, this message translates to:
  /// **'Section'**
  String get section;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @oneTime.
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get oneTime;

  /// No description provided for @addSession.
  ///
  /// In en, this message translates to:
  /// **'Add Class'**
  String get addSession;

  /// No description provided for @editSession.
  ///
  /// In en, this message translates to:
  /// **'Edit Class'**
  String get editSession;

  /// No description provided for @deleteSession.
  ///
  /// In en, this message translates to:
  /// **'Delete Class'**
  String get deleteSession;

  /// No description provided for @sessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Class / Subject Name'**
  String get sessionTitle;

  /// No description provided for @sessionTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Data Structures'**
  String get sessionTitleHint;

  /// No description provided for @sessionType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get sessionType;

  /// No description provided for @sessionLocation.
  ///
  /// In en, this message translates to:
  /// **'Hall / Lab (Optional)'**
  String get sessionLocation;

  /// No description provided for @sessionLocationHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Hall 3, Lab B'**
  String get sessionLocationHint;

  /// No description provided for @recurringWeekly.
  ///
  /// In en, this message translates to:
  /// **'Repeats every week'**
  String get recurringWeekly;

  /// No description provided for @dayOfWeek.
  ///
  /// In en, this message translates to:
  /// **'Day of week'**
  String get dayOfWeek;

  /// No description provided for @specificDate.
  ///
  /// In en, this message translates to:
  /// **'Specific Date'**
  String get specificDate;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start Time'**
  String get startTime;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End Time'**
  String get endTime;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @membersTitle.
  ///
  /// In en, this message translates to:
  /// **'Gang Members'**
  String get membersTitle;

  /// No description provided for @adminBadge.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get adminBadge;

  /// No description provided for @memberBadge.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get memberBadge;

  /// No description provided for @youBadge.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youBadge;

  /// No description provided for @kickMember.
  ///
  /// In en, this message translates to:
  /// **'Kick'**
  String get kickMember;

  /// No description provided for @kickMemberConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from this gang?'**
  String kickMemberConfirm(String name);

  /// No description provided for @leaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Leave Gang'**
  String get leaveGroup;

  /// No description provided for @leaveGroupConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to leave {name}?'**
  String leaveGroupConfirm(String name);

  /// No description provided for @deleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete Gang'**
  String get deleteGroup;

  /// No description provided for @deleteGroupConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} permanently for all members?'**
  String deleteGroupConfirm(String name);

  /// No description provided for @joinRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Join Requests'**
  String get joinRequestsTitle;

  /// No description provided for @noJoinRequests.
  ///
  /// In en, this message translates to:
  /// **'No pending join requests'**
  String get noJoinRequests;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get reject;

  /// No description provided for @shareInvite.
  ///
  /// In en, this message translates to:
  /// **'Share Invite'**
  String get shareInvite;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy Code'**
  String get copyCode;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy Link'**
  String get copyLink;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// No description provided for @regenerateCode.
  ///
  /// In en, this message translates to:
  /// **'New Code'**
  String get regenerateCode;

  /// No description provided for @inviteShareMessage.
  ///
  /// In en, this message translates to:
  /// **'Join my gang \"{groupName}\" on ZapiraAttendance!\nInvite Code: {code}\nLink: {link}'**
  String inviteShareMessage(String groupName, String code, String link);

  /// No description provided for @adminSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Controls'**
  String get adminSettingsTitle;

  /// No description provided for @notificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Group Notification Time'**
  String get notificationSettings;

  /// No description provided for @notificationTimeDesc.
  ///
  /// In en, this message translates to:
  /// **'Daily push notification sent to the gang before class days'**
  String get notificationTimeDesc;

  /// No description provided for @votingRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Voting Window Rules'**
  String get votingRulesTitle;

  /// No description provided for @votingModeDayBefore.
  ///
  /// In en, this message translates to:
  /// **'Day before only (Default)'**
  String get votingModeDayBefore;

  /// No description provided for @votingModeDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'Up to X days before'**
  String get votingModeDaysBefore;

  /// No description provided for @votingModeHoursBefore.
  ///
  /// In en, this message translates to:
  /// **'X hours before class'**
  String get votingModeHoursBefore;

  /// No description provided for @votingModeAlwaysOpen.
  ///
  /// In en, this message translates to:
  /// **'Always open until class day'**
  String get votingModeAlwaysOpen;

  /// No description provided for @votingWindowValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Number of days / hours'**
  String get votingWindowValueLabel;

  /// No description provided for @votingCutoffTime.
  ///
  /// In en, this message translates to:
  /// **'Voting Cutoff Time'**
  String get votingCutoffTime;

  /// No description provided for @sendReminderNow.
  ///
  /// In en, this message translates to:
  /// **'Send Push Reminder Now'**
  String get sendReminderNow;

  /// No description provided for @reminderSentSuccess.
  ///
  /// In en, this message translates to:
  /// **'Reminder queued for all gang members!'**
  String get reminderSentSuccess;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Guest Name'**
  String get editProfile;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @notificationsPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Push Notifications'**
  String get notificationsPermissionTitle;

  /// No description provided for @enableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Enable Push Notifications'**
  String get enableNotifications;

  /// No description provided for @notificationsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications Active'**
  String get notificationsEnabled;

  /// No description provided for @scheduleManagement.
  ///
  /// In en, this message translates to:
  /// **'Lectures & Sections Schedule'**
  String get scheduleManagement;

  /// No description provided for @noSessionsYet.
  ///
  /// In en, this message translates to:
  /// **'No lectures or sections added yet. Tap + to add your timetable!'**
  String get noSessionsYet;

  /// No description provided for @switchGroup.
  ///
  /// In en, this message translates to:
  /// **'Switch Gang'**
  String get switchGroup;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @mon.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get mon;

  /// No description provided for @tue.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tue;

  /// No description provided for @wed.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wed;

  /// No description provided for @thu.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thu;

  /// No description provided for @fri.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get fri;

  /// No description provided for @sat.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get sat;

  /// No description provided for @sun.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sun;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @yourVote.
  ///
  /// In en, this message translates to:
  /// **'Your Vote'**
  String get yourVote;

  /// No description provided for @changeVote.
  ///
  /// In en, this message translates to:
  /// **'Change Vote'**
  String get changeVote;

  /// No description provided for @voteSaved.
  ///
  /// In en, this message translates to:
  /// **'Your attendance status has been updated!'**
  String get voteSaved;

  /// No description provided for @votingNotOpenYet.
  ///
  /// In en, this message translates to:
  /// **'Voting is only allowed within the admin\'s configured window.'**
  String get votingNotOpenYet;

  /// No description provided for @invitePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been invited!'**
  String get invitePreviewTitle;

  /// No description provided for @invitePreviewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Request to join \"{groupName}\" as {name}'**
  String invitePreviewSubtitle(String groupName, String name);

  /// No description provided for @linkDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Link Another Device'**
  String get linkDeviceTitle;

  /// No description provided for @linkDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your same name, gangs, and notifications across phone and browser without duplicating your profile.'**
  String get linkDeviceSubtitle;

  /// No description provided for @generateLinkCode.
  ///
  /// In en, this message translates to:
  /// **'Generate Link Code'**
  String get generateLinkCode;

  /// No description provided for @linkCodeReadyHint.
  ///
  /// In en, this message translates to:
  /// **'Enter this code on your other device (valid for 10 min, single-use):'**
  String get linkCodeReadyHint;

  /// No description provided for @alreadyHaveDevice.
  ///
  /// In en, this message translates to:
  /// **'Already using another device? Link it'**
  String get alreadyHaveDevice;

  /// No description provided for @enterLinkCode.
  ///
  /// In en, this message translates to:
  /// **'Device Link Code'**
  String get enterLinkCode;

  /// No description provided for @enterLinkCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter 6-character code or paste link'**
  String get enterLinkCodeHint;

  /// No description provided for @linkDeviceNow.
  ///
  /// In en, this message translates to:
  /// **'Link This Device'**
  String get linkDeviceNow;

  /// No description provided for @linkCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Link code is invalid or expired. Please generate a new one.'**
  String get linkCodeInvalid;

  /// No description provided for @deviceLinkedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Device linked! Your profile and gangs are synced.'**
  String get deviceLinkedSuccess;

  /// No description provided for @openLinkCodeScreen.
  ///
  /// In en, this message translates to:
  /// **'Enter code from another device'**
  String get openLinkCodeScreen;

  /// No description provided for @shareLinkCodeMessage.
  ///
  /// In en, this message translates to:
  /// **'Open ZapiraAttendance on your other device with this link code: {code}\n{link}'**
  String shareLinkCodeMessage(String code, String link);

  /// No description provided for @dayOffTomorrowTitle.
  ///
  /// In en, this message translates to:
  /// **'No classes tomorrow!'**
  String get dayOffTomorrowTitle;

  /// No description provided for @dayOffTomorrowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'There are no lectures or sections scheduled for tomorrow, so voting and reminders are paused.'**
  String get dayOffTomorrowSubtitle;

  /// No description provided for @noReminderNoClasses.
  ///
  /// In en, this message translates to:
  /// **'Reminders are only sent when classes are scheduled for tomorrow.'**
  String get noReminderNoClasses;

  /// No description provided for @appUpdateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Available (v{version})'**
  String appUpdateAvailableTitle(String version);

  /// No description provided for @appUpdateCurrentVersion.
  ///
  /// In en, this message translates to:
  /// **'Current version: v{version}'**
  String appUpdateCurrentVersion(String version);

  /// No description provided for @appUpdateNow.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get appUpdateNow;

  /// No description provided for @appUpdateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get appUpdateLater;

  /// No description provided for @appUpdateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading update... {percent}%'**
  String appUpdateDownloading(int percent);

  /// No description provided for @appUpdateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Opening installer...'**
  String get appUpdateInstalling;

  /// No description provided for @appUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download update. Please try again.'**
  String get appUpdateFailed;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get checkForUpdates;

  /// No description provided for @appUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the latest version!'**
  String get appUpToDate;

  /// No description provided for @appVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'App Updates'**
  String get appVersionTitle;

  /// No description provided for @projectDiscussion.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get projectDiscussion;

  /// No description provided for @midtermExam.
  ///
  /// In en, this message translates to:
  /// **'Midterm'**
  String get midtermExam;

  /// No description provided for @finalExam.
  ///
  /// In en, this message translates to:
  /// **'Final Exam'**
  String get finalExam;

  /// No description provided for @selectSessionsToAttend.
  ///
  /// In en, this message translates to:
  /// **'Pick which classes you\'ll attend'**
  String get selectSessionsToAttend;

  /// No description provided for @attendingAllSessions.
  ///
  /// In en, this message translates to:
  /// **'All classes'**
  String get attendingAllSessions;

  /// No description provided for @attendingSessionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count}/{total} classes'**
  String attendingSessionsCount(int count, int total);

  /// No description provided for @cancelForThisDay.
  ///
  /// In en, this message translates to:
  /// **'Cancel today only'**
  String get cancelForThisDay;

  /// No description provided for @cancelSessionDayConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel \"{title}\" for {date} only? The weekly schedule will stay intact.'**
  String cancelSessionDayConfirm(String title, String date);

  /// No description provided for @sessionCancelledForDay.
  ///
  /// In en, this message translates to:
  /// **'Cancelled for this date only'**
  String get sessionCancelledForDay;

  /// No description provided for @cancelledDatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancelled dates'**
  String get cancelledDatesTitle;

  /// No description provided for @restoreDate.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreDate;

  /// No description provided for @termSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Semester & Phases'**
  String get termSettingsTitle;

  /// No description provided for @termNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Semester Name'**
  String get termNameLabel;

  /// No description provided for @termNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Fall 2026'**
  String get termNameHint;

  /// No description provided for @termStartDate.
  ///
  /// In en, this message translates to:
  /// **'Term Start'**
  String get termStartDate;

  /// No description provided for @termEndDate.
  ///
  /// In en, this message translates to:
  /// **'Weekly Classes End'**
  String get termEndDate;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @pausedPeriodsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pause Weekly Classes'**
  String get pausedPeriodsTitle;

  /// No description provided for @pausedPeriodsDesc.
  ///
  /// In en, this message translates to:
  /// **'Temporarily pauses recurring lectures & sections (e.g. midterms or project discussions) while keeping dated special events active.'**
  String get pausedPeriodsDesc;

  /// No description provided for @addPausedPeriod.
  ///
  /// In en, this message translates to:
  /// **'Add Pause Period'**
  String get addPausedPeriod;

  /// No description provided for @pausePeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Period Name'**
  String get pausePeriodLabel;

  /// No description provided for @pausePeriodHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Project Discussions'**
  String get pausePeriodHint;

  /// No description provided for @pausedBanner.
  ///
  /// In en, this message translates to:
  /// **'Weekly classes paused: {label}'**
  String pausedBanner(String label);

  /// No description provided for @squadRanksTitle.
  ///
  /// In en, this message translates to:
  /// **'Squad Ranks'**
  String get squadRanksTitle;

  /// No description provided for @rankBronze.
  ///
  /// In en, this message translates to:
  /// **'Bronze'**
  String get rankBronze;

  /// No description provided for @rankSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get rankSilver;

  /// No description provided for @rankGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get rankGold;

  /// No description provided for @rankPlatinum.
  ///
  /// In en, this message translates to:
  /// **'Platinum'**
  String get rankPlatinum;

  /// No description provided for @rankDiamond.
  ///
  /// In en, this message translates to:
  /// **'Diamond'**
  String get rankDiamond;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count} streak'**
  String streakDays(int count);

  /// No description provided for @attendedOutOf.
  ///
  /// In en, this message translates to:
  /// **'{attended}/{total} days'**
  String attendedOutOf(int attended, int total);

  /// No description provided for @noClassDaysYet.
  ///
  /// In en, this message translates to:
  /// **'No class days recorded yet in this term.'**
  String get noClassDaysYet;

  /// No description provided for @nudgeButton.
  ///
  /// In en, this message translates to:
  /// **'Nudge'**
  String get nudgeButton;

  /// No description provided for @nudgeSent.
  ///
  /// In en, this message translates to:
  /// **'Nudged {name}!'**
  String nudgeSent(String name);

  /// No description provided for @nudgeCooldown.
  ///
  /// In en, this message translates to:
  /// **'Already nudged recently! Try again later.'**
  String get nudgeCooldown;

  /// No description provided for @recentActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Changes'**
  String get recentActivityTitle;

  /// No description provided for @activityVotedAttending.
  ///
  /// In en, this message translates to:
  /// **'voted Attending'**
  String get activityVotedAttending;

  /// No description provided for @activityVotedAbsent.
  ///
  /// In en, this message translates to:
  /// **'voted Absent'**
  String get activityVotedAbsent;

  /// No description provided for @activityChangedToAttending.
  ///
  /// In en, this message translates to:
  /// **'switched Absent → Attending'**
  String get activityChangedToAttending;

  /// No description provided for @activityChangedToAbsent.
  ///
  /// In en, this message translates to:
  /// **'switched Attending → Absent'**
  String get activityChangedToAbsent;

  /// No description provided for @forceUpdateRequiredNote.
  ///
  /// In en, this message translates to:
  /// **'This update is required to continue using ZapiraAttendance.'**
  String get forceUpdateRequiredNote;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
