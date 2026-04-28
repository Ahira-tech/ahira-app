import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class AppLocalizations {
  final Locale locale;

  const AppLocalizations(this.locale);

  static const supportedLocales = [
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
  ];

  static const localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    _AppLocalizationsDelegate(),
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  static AppLocalizations of(BuildContext context) {
    return maybeOf(context) ?? const AppLocalizations(Locale('en'));
  }

  static AppLocalizations? maybeOf(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const _localizedValues = <String, Map<String, String>>{
    'en': {
      'appTitle': 'Ahira',
      'signIn': 'Sign In',
      'createAccount': 'Create Account',
      'email': 'Email',
      'password': 'Password',
      'confirmPassword': 'Confirm Password',
      'yourName': 'Your Name',
      'welcomeBack': 'Welcome back',
      'joinAhira': 'Join Ahira',
      'newHere': 'New here?',
      'alreadyAccount': 'Already have an account?',
      'createAccountArrow': 'Create an account ->',
      'signInArrow': 'Sign in ->',
      'fillAllFields': 'Please fill in all fields.',
      'passwordLength': 'Password must be at least 6 characters.',
      'passwordMismatch': 'Passwords do not match.',
      'messageAhira': 'Message Ahira...',
      'clearChat': 'Clear chat',
      'today': 'Today',
      'offlineMode': 'Offline mode',
      'onlineMode': 'Online mode',
      'retry': 'Retry',
      'reminderSaved': 'Reminder saved',
      'chatUnavailable':
          'Live chat is warming up, so Ahira is using backup online mode.',
      'home': 'Home',
      'planner': 'Planner',
      'wellness': 'Wellness',
      'settings': 'Settings',
      'language': 'Language',
      'english': 'English',
      'hindi': 'Hindi',
      'marathi': 'Marathi',
      'logout': 'Sign Out',
      'deleteMyData': 'Delete My Data',
      'secretChat': 'Secret chat',
      'enabled': 'Enabled',
      'disabled': 'Disabled',
      'dailyWaterGoal': 'Daily water goal',
      'editProfile': 'Edit profile',
      'nameAndBasics': 'Name and account basics',
      'save': 'Save',
      'cancel': 'Cancel',
      'myPlanner': 'My Planner',
      'add': '+ Add',
      'pickDate': 'Pick Date',
      'pickTime': 'Pick Time',
      'addReminderTaskEvent': 'Add Reminder / Task / Event',
      'whatRemember': 'What do you want to remember?',
      'nothingUrgent': 'Nothing urgent right now',
      'noUpcomingTasks': 'No upcoming tasks',
      'completedTasksHere': 'Completed tasks will appear here',
      'offlineBanner': 'You are offline. Ahira will reply with saved support.',
      'chatHint': 'Always here for you',
      'delete': 'Delete',
      'startingServer': 'Starting server... please wait',
      'serverWakeDetail':
          'Ahira is waking up the backend and will continue in a moment.',
      'temporaryIssue': 'Something went wrong. Please try again.',
    },
    'hi': {
      'appTitle': 'अहिरा',
      'signIn': 'साइन इन',
      'createAccount': 'खाता बनाएं',
      'email': 'ईमेल',
      'password': 'पासवर्ड',
      'confirmPassword': 'पासवर्ड की पुष्टि करें',
      'yourName': 'आपका नाम',
      'welcomeBack': 'वापसी पर स्वागत है',
      'joinAhira': 'अहिरा से जुड़ें',
      'newHere': 'यहाँ नए हैं?',
      'alreadyAccount': 'क्या आपका खाता है?',
      'createAccountArrow': 'खाता बनाएं ->',
      'signInArrow': 'साइन इन ->',
      'fillAllFields': 'कृपया सभी फ़ील्ड भरें।',
      'passwordLength': 'पासवर्ड कम से कम 6 अक्षरों का होना चाहिए।',
      'passwordMismatch': 'पासवर्ड मेल नहीं खाते हैं।',
      'messageAhira': 'अहिरा को संदेश लिखें...',
      'clearChat': 'चैट साफ करें',
      'today': 'आज',
      'offlineMode': 'ऑफलाइन मोड',
      'onlineMode': 'ऑनलाइन मोड',
      'retry': 'फिर से कोशिश करें',
      'reminderSaved': 'रिमाइंडर सेव हो गया',
      'chatUnavailable':
          'लाइव चैट अभी शुरू हो रही है, इसलिए अहिरा बैकअप ऑनलाइन मोड का उपयोग कर रही है।',
      'home': 'होम',
      'planner': 'प्लानर',
      'wellness': 'वेलनेस',
      'settings': 'सेटिंग्स',
      'language': 'भाषा',
      'english': 'English',
      'hindi': 'हिंदी',
      'marathi': 'मराठी',
      'logout': 'साइन आउट',
      'deleteMyData': 'मेरा डेटा हटाएं',
      'secretChat': 'प्राइवेट चैट',
      'enabled': 'चालू',
      'disabled': 'बंद',
      'dailyWaterGoal': 'रोज़ का पानी लक्ष्य',
      'editProfile': 'प्रोफ़ाइल संपादित करें',
      'nameAndBasics': 'नाम और खाता जानकारी',
      'save': 'सेव',
      'cancel': 'रद्द करें',
      'myPlanner': 'मेरा प्लानर',
      'add': '+ जोड़ें',
      'pickDate': 'तारीख चुनें',
      'pickTime': 'समय चुनें',
      'addReminderTaskEvent': 'रिमाइंडर / टास्क / इवेंट जोड़ें',
      'whatRemember': 'आप क्या याद रखना चाहते हैं?',
      'nothingUrgent': 'अभी कुछ भी ज़रूरी नहीं है',
      'noUpcomingTasks': 'कोई आने वाले कार्य नहीं हैं',
      'completedTasksHere': 'पूर्ण कार्य यहाँ दिखाई देंगे',
      'offlineBanner':
          'आप ऑफलाइन हैं। अहिरा सेव किए गए सपोर्ट से जवाब देगी।',
      'chatHint': 'हमेशा आपके साथ',
      'delete': 'हटाएं',
      'startingServer': 'सर्वर शुरू हो रहा है... कृपया प्रतीक्षा करें',
      'serverWakeDetail':
          'अहिरा बैकएंड को जगा रही है और एक पल में जारी रहेगी।',
      'temporaryIssue': 'कुछ गलत हो गया। कृपया फिर से कोशिश करें।',
    },
    'mr': {
      'appTitle': 'अहिरा',
      'signIn': 'साइन इन',
      'createAccount': 'खाते तयार करा',
      'email': 'ईमेल',
      'password': 'पासवर्ड',
      'confirmPassword': 'पासवर्ड पुन्हा लिहा',
      'yourName': 'तुमचे नाव',
      'welcomeBack': 'पुन्हा स्वागत आहे',
      'joinAhira': 'अहिराशी जोडा',
      'newHere': 'इथे नवीन आहात?',
      'alreadyAccount': 'आधीच खाते आहे?',
      'createAccountArrow': 'खाते तयार करा ->',
      'signInArrow': 'साइन इन ->',
      'fillAllFields': 'कृपया सर्व माहिती भरा.',
      'passwordLength': 'पासवर्ड किमान 6 अक्षरी असावा.',
      'passwordMismatch': 'पासवर्ड जुळत नाहीत.',
      'messageAhira': 'अहिराला संदेश पाठवा...',
      'clearChat': 'चॅट साफ करा',
      'today': 'आज',
      'offlineMode': 'ऑफलाइन मोड',
      'onlineMode': 'ऑनलाइन मोड',
      'retry': 'पुन्हा प्रयत्न करा',
      'reminderSaved': 'रिमाइंडर जतन झाला',
      'chatUnavailable':
          'लाइव्ह चॅट सुरू होत आहे, त्यामुळे अहिरा बॅकअप ऑनलाइन मोड वापरत आहे.',
      'home': 'होम',
      'planner': 'प्लॅनर',
      'wellness': 'वेलनेस',
      'settings': 'सेटिंग्स',
      'language': 'भाषा',
      'english': 'English',
      'hindi': 'हिंदी',
      'marathi': 'मराठी',
      'logout': 'साइन आउट',
      'deleteMyData': 'माझा डेटा हटवा',
      'secretChat': 'खासगी चॅट',
      'enabled': 'चालू',
      'disabled': 'बंद',
      'dailyWaterGoal': 'दररोजचे पाण्याचे लक्ष्य',
      'editProfile': 'प्रोफाइल संपादित करा',
      'nameAndBasics': 'नाव आणि खाते माहिती',
      'save': 'जतन करा',
      'cancel': 'रद्द करा',
      'myPlanner': 'माझा प्लॅनर',
      'add': '+ जोडा',
      'pickDate': 'तारीख निवडा',
      'pickTime': 'वेळ निवडा',
      'addReminderTaskEvent': 'रिमाइंडर / काम / कार्यक्रम जोडा',
      'whatRemember': 'तुम्हाला काय लक्षात ठेवायचे आहे?',
      'nothingUrgent': 'आत्ता काही तातडीचे नाही',
      'noUpcomingTasks': 'पुढील कामे नाहीत',
      'completedTasksHere': 'पूर्ण केलेली कामे येथे दिसतील',
      'offlineBanner':
          'तुम्ही ऑफलाइन आहात. अहिरा जतन केलेल्या मदतीने उत्तर देईल.',
      'chatHint': 'नेहमी तुमच्यासोबत',
      'delete': 'हटवा',
      'startingServer': 'सर्व्हर सुरू होत आहे... कृपया थांबा',
      'serverWakeDetail':
          'अहिरा बॅकएंड जागा करत आहे आणि लगेच पुढे जाईल.',
      'temporaryIssue': 'काहीतरी चुकले. कृपया पुन्हा प्रयत्न करा.',
    },
  };

  String _text(String key) {
    return _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['en']![key] ??
        key;
  }

  String get appTitle => _text('appTitle');
  String get signIn => _text('signIn');
  String get createAccount => _text('createAccount');
  String get email => _text('email');
  String get password => _text('password');
  String get confirmPassword => _text('confirmPassword');
  String get yourName => _text('yourName');
  String get welcomeBack => _text('welcomeBack');
  String get joinAhira => _text('joinAhira');
  String get newHere => _text('newHere');
  String get alreadyAccount => _text('alreadyAccount');
  String get createAccountArrow => _text('createAccountArrow');
  String get signInArrow => _text('signInArrow');
  String get fillAllFields => _text('fillAllFields');
  String get passwordLength => _text('passwordLength');
  String get passwordMismatch => _text('passwordMismatch');
  String get messageAhira => _text('messageAhira');
  String get clearChat => _text('clearChat');
  String get today => _text('today');
  String get offlineMode => _text('offlineMode');
  String get onlineMode => _text('onlineMode');
  String get retry => _text('retry');
  String get reminderSaved => _text('reminderSaved');
  String get chatUnavailable => _text('chatUnavailable');
  String get home => _text('home');
  String get planner => _text('planner');
  String get wellness => _text('wellness');
  String get settings => _text('settings');
  String get language => _text('language');
  String get english => _text('english');
  String get hindi => _text('hindi');
  String get marathi => _text('marathi');
  String get logout => _text('logout');
  String get deleteMyData => _text('deleteMyData');
  String get secretChat => _text('secretChat');
  String get enabled => _text('enabled');
  String get disabled => _text('disabled');
  String get dailyWaterGoal => _text('dailyWaterGoal');
  String get editProfile => _text('editProfile');
  String get nameAndBasics => _text('nameAndBasics');
  String get save => _text('save');
  String get cancel => _text('cancel');
  String get myPlanner => _text('myPlanner');
  String get add => _text('add');
  String get pickDate => _text('pickDate');
  String get pickTime => _text('pickTime');
  String get addReminderTaskEvent => _text('addReminderTaskEvent');
  String get whatRemember => _text('whatRemember');
  String get nothingUrgent => _text('nothingUrgent');
  String get noUpcomingTasks => _text('noUpcomingTasks');
  String get completedTasksHere => _text('completedTasksHere');
  String get offlineBanner => _text('offlineBanner');
  String get chatHint => _text('chatHint');
  String get delete => _text('delete');
  String get startingServer => _text('startingServer');
  String get serverWakeDetail => _text('serverWakeDetail');
  String get temporaryIssue => _text('temporaryIssue');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.supportedLocales.any(
        (supported) => supported.languageCode == locale.languageCode,
      );

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
