/// Uyghur (ئۇيغۇرچە) strings. The whole app reads text from here.
/// NOTE: Have a native Uyghur speaker review these before release.
class Ug {
  Ug._();

  static const appName = 'مۇئەززىن';

  // ---- Prayer names (keys match PrayerDay.prayerKeys) ----
  static const prayerNames = {
    'imsak': 'بامدات',
    'gunes': 'قۇياش',
    'ogle': 'پېشىن',
    'ikindi': 'ئەسىر',
    'aksam': 'ئاخشام',
    'yatsi': 'خۇپتەن',
  };
  static const friday = 'جۈمە نامىزى';

  // ---- Navigation ----
  static const navTimes = 'ۋاقىتلار';
  static const navQibla = 'قىبلە';
  static const navCalendar = 'تەقۋىم';
  static const navTasbih = 'تەسبىھ';
  static const navSettings = 'تەڭشەك';

  // ---- Calendars ----
  /// Index 0 = Monday ... 6 = Sunday (DateTime.weekday - 1)
  static const weekdays = [
    'دۈشەنبە', 'سەيشەنبە', 'چارشەنبە', 'پەيشەنبە', 'جۈمە', 'شەنبە', 'يەكشەنبە',
  ];
  static const weekdaysShort = ['دۈ', 'سە', 'چا', 'پە', 'جۈ', 'شە', 'يە'];

  static const gregorianMonths = [
    'يانۋار', 'فېۋرال', 'مارت', 'ئاپرېل', 'ماي', 'ئىيۇن',
    'ئىيۇل', 'ئاۋغۇست', 'سېنتەبىر', 'ئۆكتەبىر', 'نويابىر', 'دېكابىر',
  ];

  static const hijriMonths = [
    'مۇھەررەم', 'سەپەر', 'رەبىئۇلئەۋۋەل', 'رەبىئۇلئاخىر',
    'جۈمادىئۇلئەۋۋەل', 'جۈمادىئۇلئاخىر', 'رەجەب', 'شەئبان',
    'رامىزان', 'شەۋۋال', 'زۇلقەئدە', 'زۇلھەججە',
  ];

  static String weekday(DateTime d) => weekdays[d.weekday - 1];
  static String gregorian(DateTime d) =>
      '${d.day} ${gregorianMonths[d.month - 1]} ${d.year}';
  static String gregorianWithDay(DateTime d) => '${gregorian(d)}، ${weekday(d)}';
  static String monthYear(DateTime d) => '${gregorianMonths[d.month - 1]} ${d.year}';
  static String hijri(int day, int month, int year) =>
      '$day ${hijriMonths[(month - 1).clamp(0, 11)]} $year';
  static String hijriMonthName(int month) => hijriMonths[(month - 1).clamp(0, 11)];

  // ---- Fasting labels ----
  static const whiteDayFast = 'ئاق كۈن روزىسى';
  static String monThuFast(DateTime d) =>
      d.weekday == DateTime.monday ? 'دۈشەنبە روزىسى' : 'پەيشەنبە روزىسى';
  static String whiteAndMonThu(DateTime d) =>
      'ئاق كۈن ۋە ${d.weekday == DateTime.monday ? 'دۈشەنبە' : 'پەيشەنبە'} روزىسى';

  // ---- Home ----
  static const location = 'ئورنى';
  static const nextPrayer = 'كېيىنكى ۋاقىت';
  static const upcomingFasts = 'يېقىنلاشقان روزا كۈنلىرى';
  static String todayFast(String label) => 'بۈگۈن: $label';
  static String remaining(int h, int m) =>
      h > 0 ? '$h سائەت $m مىنۇت قالدى' : '$m مىنۇت قالدى';
  static const needSetup = 'باشلاش ئۈچۈن «تەڭشەك»تىن ئورنىڭىزنى تاللاڭ.';

  // Location (no login)
  static const locationSection = 'ئورۇن';
  static const locationHint =
      'ناماز ۋاقتى ئورنىڭىزغا قاراپ ھېسابلىنىدۇ. GPS ياكى شەھەر نامىنى تاللاڭ.';
  static const useGps = 'ھازىرقى ئورنۇمنى ئىشلىتىش';
  static const cityLabel = 'شەھەر (لاتىنچە، مەسىلەن: Istanbul)';
  static const countryLabel = 'دۆلەت (لاتىنچە، مەسىلەن: Turkey)';
  static const useCity = 'شەھەرنى ئىشلىتىش';
  static const locationSaved = 'ئورۇن ساقلاندى';
  static const currentGpsName = 'ھازىرقى ئورۇن';
  static const sourceNote =
      'ۋاقىتلار دىيانەت ھېسابلاش ئۇسۇلى بىلەن ئېلىنىدۇ؛ دىيانەت جەدۋىلىدىن 1-2 مىنۇت پەرق بولۇشى مۇمكىن.';
  static String loadFailed(Object e) => 'ۋاقىتلارنى ئالغىلى بولمىدى: $e';
  static const todayPrayed = 'بۈگۈنكى نامازلار';
  static const todayPrayedHint = 'ئوقۇغان نامازلىرىڭىزنى بەلگىلەڭ';
  static const makruhTitle = 'ناماز ئوقۇش مەكرۇھ ۋاقىتلار (تەخمىنىي)';
  static const makruhSunrise = 'قۇياش چىققاندىن كېيىن';
  static const makruhNoon = 'چۈش ۋاقتى (ئىستىۋا)';
  static const makruhSunset = 'قۇياش پېتىشتىن بۇرۇن';

  // ---- Qibla ----
  static const qiblaTitle = 'قىبلە يۆنىلىشى';
  static const qiblaHint = 'تېلېفونىڭىزنى تەكشى تۇتۇڭ. كەبە بەلگىسى ئۈستىگە كەلگەندە قىبلىگە قارىغان بولىسىز.';
  static const qiblaAligned = 'قىبلىگە توغرا';
  static String qiblaDegrees(int d) => 'قىبلە: $d° (شىمالدىن)';
  static String qiblaDistance(int km) => 'كەبىگىچە: $km كىلومېتىر';
  static const locationNeeded = 'قىبلىنى ھېسابلاش ئۈچۈن ئورۇن ئىجازىتى كېرەك.';
  static const retry = 'قايتا سىناش';
  static const noCompass = 'بۇ ئۈسكۈنىدە كومپاس سېزىمچانلىقى يوق. يۇقىرىدىكى دەرىجىنى كومپاسقا ئىشلىتىڭ.';
  static const calibrate = 'كومپاسنى توغرىلاش ئۈچۈن تېلېفوننى «8» شەكلىدە ئايلاندۇرۇڭ.';
  static const north = 'ش';

  // ---- Tasbih ----
  static const tasbihTitle = 'تەسبىھ';
  static const tasbihTarget = 'نىشان';
  static const tasbihFree = 'چەكسىز';
  static const tasbihReset = 'نۆلگە قايتۇرۇش';
  static const tasbihDone = 'نىشانغا يەتتى';
  static const tasbihTap = 'ساناش ئۈچۈن چېكىڭ';

  // ---- Calendar ----
  static const calendarTitle = 'تەقۋىم';
  static const monthTable = 'ئايلىق ۋاقىتلار جەدۋىلى';
  static const legendWhite = 'ئاق كۈن';
  static const legendMonThu = 'دۈشەنبە / پەيشەنبە';
  static const colDate = 'چېسلا';

  // ---- Settings ----
  static const settings = 'تەڭشەك';
  static const notifications = 'ناماز ئۇقتۇرۇشلىرى';
  static const notifyThis = 'ئۇقتۇرۇش';
  static const leadBefore = 'ۋاقىتتىن بۇرۇن ئاگاھلاندۇرۇش';
  static const onTime = 'ۋاقتىدا';
  static String minutes(int m) => '$m مىنۇت';
  static const silentThis = 'ناماز ۋاقتىدا تېلېفوننى جىمجىت قىلىش';
  static const silentDuration = 'جىمجىت تۇرۇش ۋاقتى';

  // Notification sound
  static const sound = 'ئۇقتۇرۇش ئاۋازى';
  static const soundDefault = 'كۆڭۈلدىكى ئاۋاز';
  static const soundPickPhone = 'تېلېفوندىن تاللاش';
  static const soundPreview = 'سىناپ ئاڭلاش';
  static const soundStop = 'توختىتىش';
  static const soundApplyAll = 'بارلىق ۋاقىتقا قوللىنىش';
  static const soundNoBundled =
      'ئەزان ئاۋازى ئۇلانمىغان. ئاۋاز ھۆججىتىنى android_native/res/raw ئىچىگە قويۇڭ.';
  static const soundAndroidOnly = 'ئاۋاز تاللاش پەقەت Android دا قوللىنىدۇ.';
  static const soundBundledHeader = 'ئەزان ئاۋازلىرى';

  // Friday
  static const fridaySection = 'جۈمە نامىزى';
  static const fridayReminder = 'جۈمە نامىزىدىن بۇرۇن ئەسكەرتىش';
  static const fridayLead = 'قانچىلىك بۇرۇن ئەسكەرتىش';
  static const fridaySilent = 'جۈمە نامىزىدا جىمجىت قىلىش';
  static const fridayTitle = 'جۈمە نامىزى';
  static String fridayBefore(int m) => 'جۈمە نامىزىغا $m مىنۇت قالدى';
  static const fridayNow = 'جۈمە ناماز ۋاقتى كىردى';

  // Silent mode permission
  static const silentSection = 'جىمجىت ھالەت';
  static const silentNeedAccess =
      'جىمجىت ھالەت ئۈچۈن «ئاۋارە قىلماڭ» (Do Not Disturb) ئىجازىتى كېرەك.';
  static const silentGrant = 'ئىجازەت بېرىش';
  static const silentGranted = 'ئىجازەت بېرىلگەن';
  static const silentIosNote = 'iPhone دا ئاپتوماتىك جىمجىت قىلىش قوللىمايدۇ.';

  // Status bar notification + widget
  static const statusSection = 'ئۇقتۇرۇش يولى ۋە ۋىجېت';
  static const statusNotif = 'ئۇقتۇرۇش يولىدا بارلىق ناماز ۋاقىتلىرىنى كۆرسىتىش';
  static const statusNotifHint = 'ئۈستىدىن تارتقاندا ئالتە ۋاقىت بىر قۇردا كۆرۈنىدۇ.';
  static const widgetAdd = 'ئاساسىي ئېكرانغا ۋىجېت قوشۇش';
  static const widgetManual =
      'ئاساسىي ئېكراننى ئۇزۇن بېسىپ «ۋىجېت» دىن «مۇئەززىن» نى تاللاڭ.';
  static const widgetRequested = 'ۋىجېت قوشۇش ئىلتىماسى يوللاندى';
  static const statusOpenApp = 'ۋاقىتلارنى يېڭىلاش ئۈچۈن ئەپنى ئېچىڭ';
  static const fridayShort = 'جۈمە';

  // Fasting settings
  static const fastingSection = 'روزا ئەسكەرتىشلىرى';
  static const whiteDays = 'ئاق كۈن روزىسى (ھىجرىيە 13-14-15)';
  static const monThu = 'دۈشەنبە / پەيشەنبە روزىسى';
  static const sahurAlert = 'سەھەرلىك ئاگاھلاندۇرۇشى (بامداتتىن بۇرۇن)';
  static const eveningBefore = 'ئالدىنقى كۈنى كەچتە ئەسكەرتىش';
  // Ramadan
  static const ramadanSection = 'رامىزان';
  static const ramadanAlerts = 'رامىزان ئەسكەرتىشى (سەھەرلىك ۋە ئىپتار)';
  static const iftarLead = 'ئىپتاردىن بۇرۇن ئەسكەرتىش';
  static const ramadanFast = 'رامىزان روزىسى';
  static const notifIftarTitle = 'ئىپتار ۋاقتى';
  static String notifIftarBody(int lead) =>
      lead == 0 ? 'ئىپتار ۋاقتى كىردى' : 'ئىپتارغا $lead مىنۇت قالدى';
  static const save = 'ساقلاش';
  static const saved = 'ساقلاندى';

  // ---- Notifications ----
  static const chPrayer = 'ناماز ۋاقىتلىرى';
  static const chFasting = 'روزا ئەسكەرتىشلىرى';
  static const notifPrayerTitle = 'ناماز ۋاقتى';
  static String notifPrayerBody(String name, int lead) => lead == 0
      ? '$name ۋاقتى كىردى'
      : '$name ۋاقتىغا $lead مىنۇت قالدى';
  static const notifTomorrowFastTitle = 'ئەتە روزا كۈنى';
  static String notifTomorrowFastBody(String label) =>
      '$label — نىيەت قىلىشنى ئۇنتۇماڭ.';
  static const notifSahurTitle = 'سەھەرلىك ۋاقتى';
  static String notifSahurBody(String label, int lead) =>
      '$label — بامداتقا $lead مىنۇت قالدى.';
}
