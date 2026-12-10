// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'حضور الزبيرة';

  @override
  String get appSubtitle => 'اعرف مين من الشلة هيحضر الكلية بكرة';

  @override
  String get welcomeTitle => 'أهلاً بك في حضور الزبيرة';

  @override
  String get welcomeSubtitle =>
      'بدون حسابات أو تسجيل دخول — اكتب اسمك وانضم لشلتك فوراً.';

  @override
  String get yourName => 'اسمك';

  @override
  String get yourNameHint => 'مثال: عمرو، عمر، سلمى';

  @override
  String get nameRequired => 'من فضلك اكتب اسمك';

  @override
  String get nameTooShort => 'الاسم لازم يكون حرفين على الأقل';

  @override
  String get continueAsGuest => 'دخول';

  @override
  String get chooseAvatarColor => 'اختار لونك';

  @override
  String get myGroups => 'الشِلل بتاعتي';

  @override
  String get createGroup => 'إنشاء شلة جديدة';

  @override
  String get joinGroup => 'انضمام لشلة';

  @override
  String get noGroupsTitle => 'مفيش شِلل لسه';

  @override
  String get noGroupsSubtitle =>
      'اعمل شلة جديدة لصحابك في الكلية أو ادخل شلة بكود أو لينك الدعوة.';

  @override
  String get groupName => 'اسم الشلة';

  @override
  String get groupNameHint => 'مثال: شلة تالتة حاسبات';

  @override
  String get groupDescription => 'الكلية / وصف بسيط (اختياري)';

  @override
  String get groupDescriptionHint => 'مثال: هندسة - سكشن 4';

  @override
  String get groupNameRequired => 'من فضلك اكتب اسم الشلة';

  @override
  String get inviteCode => 'كود أو لينك الدعوة';

  @override
  String get inviteCodeHint => 'اكتب الكود من 6 حروف أو الصق اللينك';

  @override
  String get inviteCodeInvalid => 'كود الدعوة غير صحيح، تأكد منه وجرب تاني.';

  @override
  String get optionalJoinMessage => 'رسالة لأدمن الشلة (اختياري)';

  @override
  String get optionalJoinMessageHint => 'مثال: أنا أحمد من سكشن 2!';

  @override
  String get sendJoinRequest => 'إرسال طلب انضمام';

  @override
  String get joinRequestSent =>
      'تم إرسال طلب الانضمام! في انتظار موافقة أدمن الشلة.';

  @override
  String get alreadyMember => 'أنت بالفعل عضو في الشلة دي!';

  @override
  String get pendingRequests => 'طلبات في الانتظار';

  @override
  String get waitingApproval => 'في انتظار موافقة الأدمن';

  @override
  String get requestRejected => 'تم رفض الطلب';

  @override
  String get resubmitRequest => 'إرسال الطلب تاني';

  @override
  String get cancelRequest => 'إلغاء';

  @override
  String get tomorrowVoteTitle => 'هتحضر بكرة الكلية؟';

  @override
  String get tomorrowClasses => 'محاضرات وسكاشن بكرة';

  @override
  String get noClassesTomorrow => 'مفيش محاضرات أو سكاشن متسجلة بكرة';

  @override
  String get voteAttending => 'هحضر إن شاء الله';

  @override
  String get voteAbsent => 'مش هحضر';

  @override
  String get badgeAttended => 'حضر';

  @override
  String get badgeAbsent => 'محضرش';

  @override
  String get badgePending => 'لم يصوت';

  @override
  String get votingClosed => 'التصويت مغلق';

  @override
  String get votingOpensHint => 'التصويت متاح قبل اليوم بيوم واحد فقط';

  @override
  String votingCustomWindowHint(String window) {
    return 'موعد التصويت: $window';
  }

  @override
  String get addOptionalNote => 'ملاحظة سريعة (اختياري)';

  @override
  String get noteHint => 'مثال: جاي على السكشن بس';

  @override
  String get saveVote => 'تأكيد';

  @override
  String get tabOverview => 'الرئيسية';

  @override
  String get tabCalendar => 'التقويم';

  @override
  String get tabMembers => 'الشلة';

  @override
  String get tabAdmin => 'الأدمن';

  @override
  String get calendarTitle => 'تقويم الحضور';

  @override
  String get lectureDayLegend => 'محاضرة';

  @override
  String get sectionDayLegend => 'سكشن';

  @override
  String get bothDayLegend => 'محاضرة وسكشن';

  @override
  String selectedDaySessions(String date) {
    return 'مواعيد يوم $date';
  }

  @override
  String get noSessionsOnDay => 'مفيش محاضرات أو سكاشن في اليوم ده';

  @override
  String get attendanceListTitle => 'حضور الشلة';

  @override
  String get listViewTooltip => 'عرض قائمة';

  @override
  String get gridViewTooltip => 'عرض شبكة';

  @override
  String attendingCount(int count) {
    return '$count حضر';
  }

  @override
  String absentCount(int count) {
    return '$count محضرش';
  }

  @override
  String pendingCount(int count) {
    return '$count لم يصوت';
  }

  @override
  String get lecture => 'محاضرة';

  @override
  String get section => 'سكشن';

  @override
  String get weekly => 'أسبوعي';

  @override
  String get oneTime => 'يوم محدد';

  @override
  String get addSession => 'إضافة موعد';

  @override
  String get editSession => 'تعديل الموعد';

  @override
  String get deleteSession => 'حذف الموعد';

  @override
  String get sessionTitle => 'اسم المادة / المحاضرة';

  @override
  String get sessionTitleHint => 'مثال: هياكل بيانات';

  @override
  String get sessionType => 'النوع';

  @override
  String get sessionLocation => 'المدرج / المعمل (اختياري)';

  @override
  String get sessionLocationHint => 'مثال: مدرج 3، معمل B';

  @override
  String get recurringWeekly => 'بيتكرر كل أسبوع';

  @override
  String get dayOfWeek => 'يوم الأسبوع';

  @override
  String get specificDate => 'تاريخ محدد';

  @override
  String get startTime => 'من الساعة';

  @override
  String get endTime => 'إلى الساعة';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get confirm => 'تأكيد';

  @override
  String get membersTitle => 'أعضاء الشلة';

  @override
  String get adminBadge => 'أدمن';

  @override
  String get memberBadge => 'عضو';

  @override
  String get youBadge => 'أنت';

  @override
  String get kickMember => 'طرد';

  @override
  String kickMemberConfirm(String name) {
    return 'هل تريد طرد $name من الشلة؟';
  }

  @override
  String get leaveGroup => 'مغادرة الشلة';

  @override
  String leaveGroupConfirm(String name) {
    return 'هل أنت متأكد من مغادرة شلة $name؟';
  }

  @override
  String get deleteGroup => 'حذف الشلة';

  @override
  String deleteGroupConfirm(String name) {
    return 'حذف شلة $name نهائياً لجميع الأعضاء؟';
  }

  @override
  String get joinRequestsTitle => 'طلبات الانضمام';

  @override
  String get noJoinRequests => 'لا توجد طلبات انضمام حالياً';

  @override
  String get approve => 'موافقة';

  @override
  String get reject => 'رفض';

  @override
  String get shareInvite => 'مشاركة الدعوة';

  @override
  String get copyCode => 'نسخ الكود';

  @override
  String get copyLink => 'نسخ اللينك';

  @override
  String get copiedToClipboard => 'تم النسخ';

  @override
  String get regenerateCode => 'كود جديد';

  @override
  String inviteShareMessage(String groupName, String code, String link) {
    return 'انضم لشلة \"$groupName\" على تطبيق حضور الزبيرة!\nكود الدعوة: $code\nاللينك: $link';
  }

  @override
  String get adminSettingsTitle => 'إعدادات الأدمن';

  @override
  String get notificationSettings => 'ميعاد الإشعار الجماعي';

  @override
  String get notificationTimeDesc =>
      'إشعار يومي بيتبعت لكل الشلة قبل أيام المحاضرات لتأكيد الحضور';

  @override
  String get votingRulesTitle => 'ميعاد قابلية التصويت';

  @override
  String get votingModeDayBefore => 'قبلها بيوم واحد فقط (الافتراضي)';

  @override
  String get votingModeDaysBefore => 'قبلها بعدد أيام محدد';

  @override
  String get votingModeHoursBefore => 'قبل المحاضرة بعدد ساعات';

  @override
  String get votingModeAlwaysOpen => 'مفتوح دايماً لحد يوم المحاضرة';

  @override
  String get votingWindowValueLabel => 'عدد الأيام / الساعات';

  @override
  String get votingCutoffTime => 'آخر ميعاد للتصويت';

  @override
  String get sendReminderNow => 'ابعت إشعار تذكير للشلة دلوقتي';

  @override
  String get reminderSentSuccess => 'تم إرسال التذكير لجميع أعضاء الشلة!';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get appearance => 'المظهر';

  @override
  String get themeSystem => 'تلقائي';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get language => 'اللغة';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get editProfile => 'تعديل الاسم';

  @override
  String get profileUpdated => 'تم تحديث الاسم';

  @override
  String get notificationsPermissionTitle => 'الإشعارات';

  @override
  String get enableNotifications => 'تفعيل الإشعارات';

  @override
  String get notificationsEnabled => 'الإشعارات مفعّلة';

  @override
  String get scheduleManagement => 'جدول المحاضرات والسكاشن';

  @override
  String get noSessionsYet =>
      'لسه مفيش محاضرات أو سكاشن. اضغط + لإضافة الجدول!';

  @override
  String get switchGroup => 'تغيير الشلة';

  @override
  String get errorGeneric => 'حصل خطأ بسيط، جرب تاني.';

  @override
  String get mon => 'الإثنين';

  @override
  String get tue => 'الثلاثاء';

  @override
  String get wed => 'الأربعاء';

  @override
  String get thu => 'الخميس';

  @override
  String get fri => 'الجمعة';

  @override
  String get sat => 'السبت';

  @override
  String get sun => 'الأحد';

  @override
  String get today => 'النهاردة';

  @override
  String get tomorrow => 'بكرة';

  @override
  String get yourVote => 'تصويتك';

  @override
  String get changeVote => 'تعديل التصويت';

  @override
  String get voteSaved => 'تم تسجيل حالة حضورك بنجاح!';

  @override
  String get votingNotOpenYet =>
      'التصويت متاح فقط في الميعاد اللي حدده الأدمن.';

  @override
  String get invitePreviewTitle => 'عندك دعوة للانضمام!';

  @override
  String invitePreviewSubtitle(String groupName, String name) {
    return 'طلب انضمام لشلة \"$groupName\" باسم $name';
  }

  @override
  String get linkDeviceTitle => 'ربط جهاز تاني';

  @override
  String get linkDeviceSubtitle =>
      'استخدم نفس الاسم والشِلل والإشعارات على الموبايل والمتصفح معاً بدون ما يتكرر اسمك.';

  @override
  String get generateLinkCode => 'إنشاء كود ربط';

  @override
  String get linkCodeReadyHint =>
      'ادخل الكود ده على الجهاز التاني (صالح 10 دقايق للاستخدام مرة واحدة فقط):';

  @override
  String get alreadyHaveDevice => 'عندي جلسة على جهاز تاني؟ اربط جهازك';

  @override
  String get enterLinkCode => 'كود ربط الجهاز';

  @override
  String get enterLinkCodeHint => 'اكتب الكود من 6 حروف أو الصق رابط الربط';

  @override
  String get linkDeviceNow => 'ربط الجهاز الآن';

  @override
  String get linkCodeInvalid =>
      'كود الربط غير صحيح أو انتهت صلاحيته، أنشئ كود جديد وجرب تاني.';

  @override
  String get deviceLinkedSuccess =>
      'تم ربط جهازك بنجاح! اسمك وشِللك متزامنين دلوقتي.';

  @override
  String get openLinkCodeScreen => 'إدخال كود من جهاز تاني';

  @override
  String shareLinkCodeMessage(String code, String link) {
    return 'افتح حضور الزبيرة على جهازك التاني بكود الربط: $code\n$link';
  }

  @override
  String get dayOffTomorrowTitle => 'مفيش محاضرات بكرة!';

  @override
  String get dayOffTomorrowSubtitle =>
      'مفيش محاضرات أو سكاشن متسجلة بكرة، عشان كده التصويت والإشعارات متوقفة ليوم بكرة.';

  @override
  String get noReminderNoClasses =>
      'الإشعارات بتتبعت فقط لما يكون فيه محاضرات أو سكاشن بكرة.';

  @override
  String appUpdateAvailableTitle(String version) {
    return 'تحديث جديد متاح (v$version)';
  }

  @override
  String appUpdateCurrentVersion(String version) {
    return 'الإصدار الحالي: v$version';
  }

  @override
  String get appUpdateNow => 'تحديث الآن';

  @override
  String get appUpdateLater => 'لاحقاً';

  @override
  String appUpdateDownloading(int percent) {
    return 'جاري تحميل التحديث... $percent%';
  }

  @override
  String get appUpdateInstalling => 'جاري فتح التثبيت...';

  @override
  String get appUpdateFailed => 'حصل خطأ أثناء تحميل التحديث، جرب تاني.';

  @override
  String get checkForUpdates => 'التحقق من التحديثات';

  @override
  String get appUpToDate => 'أنت على أحدث إصدار بالفعل!';

  @override
  String get appVersionTitle => 'تحديثات التطبيق';

  @override
  String get projectDiscussion => 'مناقشة مشروع';

  @override
  String get midtermExam => 'ميدترم';

  @override
  String get finalExam => 'فاينال';

  @override
  String get selectSessionsToAttend => 'اختر المحاضرات/السكاشن اللي هتحضرها';

  @override
  String get attendingAllSessions => 'كل المواعيد';

  @override
  String attendingSessionsCount(int count, int total) {
    return '$count من $total مواعيد';
  }

  @override
  String get cancelForThisDay => 'إلغاء اليوم ده بس';

  @override
  String cancelSessionDayConfirm(String title, String date) {
    return 'إلغاء \"$title\" ليوم $date فقط بدون حذفها من الجدول الأسبوعي؟';
  }

  @override
  String get sessionCancelledForDay => 'تم إلغاء الموعد لليوم ده فقط';

  @override
  String get cancelledDatesTitle => 'أيام ملغاة';

  @override
  String get restoreDate => 'استرجاع';

  @override
  String get termSettingsTitle => 'إعدادات الترم ومراحل الكلية';

  @override
  String get termNameLabel => 'اسم الترم';

  @override
  String get termNameHint => 'مثال: الترم الأول 2026';

  @override
  String get termStartDate => 'بداية الترم';

  @override
  String get termEndDate => 'نهاية المحاضرات الأسبوعية';

  @override
  String get notSet => 'غير محدد';

  @override
  String get pausedPeriodsTitle => 'فترات تعليق المحاضرات الأسبوعية';

  @override
  String get pausedPeriodsDesc =>
      'بتوقف المحاضرات والسكاشن الأسبوعية مؤقتاً (مثل أسبوع الميدترم أو مناقشات المشاريع) مع إبقاء المواعيد المحددة بتاريخ.';

  @override
  String get addPausedPeriod => 'إضافة فترة تعليق';

  @override
  String get pausePeriodLabel => 'اسم الفترة';

  @override
  String get pausePeriodHint => 'مثال: فترة مناقشات المشاريع';

  @override
  String pausedBanner(String label) {
    return 'المحاضرات الأسبوعية موقوفة: $label';
  }

  @override
  String get squadRanksTitle => 'مستويات الحضور (الرانك)';

  @override
  String get rankBronze => 'برونز';

  @override
  String get rankSilver => 'سيلفر';

  @override
  String get rankGold => 'جولد';

  @override
  String get rankPlatinum => 'بلاتينوم';

  @override
  String get rankDiamond => 'دايموند';

  @override
  String streakDays(int count) {
    return 'سلسلة $count';
  }

  @override
  String attendedOutOf(int attended, int total) {
    return 'حضر $attended من $total يوم';
  }

  @override
  String get noClassDaysYet => 'لسه مفيش أيام محاضرات اتحسبت في الترم ده.';

  @override
  String get nudgeButton => 'انخزه';

  @override
  String nudgeSent(String name) {
    return 'تم إرسال نخزة لـ $name!';
  }

  @override
  String get nudgeCooldown => 'اتنخز بالفعل قريب! جرب تاني بعد شوية.';

  @override
  String get recentActivityTitle => 'آخر التغييرات';

  @override
  String get activityVotedAttending => 'صوّت إنه حضر';

  @override
  String get activityVotedAbsent => 'صوّت إنه محضرش';

  @override
  String get activityChangedToAttending => 'غيّر رأيه: محضرش ← حضر';

  @override
  String get activityChangedToAbsent => 'غيّر رأيه: حضر ← محضرش';

  @override
  String get forceUpdateRequiredNote =>
      'التحديث ده إجباري للاستمرار في استخدام التطبيق.';
}
