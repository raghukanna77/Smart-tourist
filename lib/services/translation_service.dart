import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TranslationService extends ChangeNotifier {
  static const String _languageKey = 'selected_language';
  
  Locale _currentLocale = const Locale('en', 'US');
  bool _isLoading = false;
  String? _errorMessage;

  // Supported languages
  static const Map<String, Map<String, String>> _supportedLanguages = {
    'en': {'name': 'English', 'nativeName': 'English', 'flag': '🇺🇸'},
    'hi': {'name': 'Hindi', 'nativeName': 'हिंदी', 'flag': '🇮🇳'},
    'ta': {'name': 'Tamil', 'nativeName': 'தமிழ்', 'flag': '🇮🇳'},
    'te': {'name': 'Telugu', 'nativeName': 'తెలుగు', 'flag': '🇮🇳'},
    'kn': {'name': 'Kannada', 'nativeName': 'ಕನ್ನಡ', 'flag': '🇮🇳'},
    'ml': {'name': 'Malayalam', 'nativeName': 'മലയാളം', 'flag': '🇮🇳'},
    'gu': {'name': 'Gujarati', 'nativeName': 'ગુજરાતી', 'flag': '🇮🇳'},
    'mr': {'name': 'Marathi', 'nativeName': 'मराठी', 'flag': '🇮🇳'},
    'bn': {'name': 'Bengali', 'nativeName': 'বাংলা', 'flag': '🇮🇳'},
    'pa': {'name': 'Punjabi', 'nativeName': 'ਪੰਜਾਬੀ', 'flag': '🇮🇳'},
    'or': {'name': 'Odia', 'nativeName': 'ଓଡ଼ିଆ', 'flag': '🇮🇳'},
  };

  // Emergency phrases in different languages
  static const Map<String, Map<String, String>> _emergencyPhrases = {
    'en': {
      'help': 'Help!',
      'emergency': 'Emergency!',
      'police': 'Call Police',
      'hospital': 'Need Hospital',
      'lost': 'I am lost',
      'tourist': 'I am a tourist',
      'no_local_language': 'I don\'t speak the local language',
      'show_id': 'Please show my ID',
      'call_emergency': 'Please call emergency number',
    },
    'hi': {
      'help': 'मदद!',
      'emergency': 'आपातकाल!',
      'police': 'पुलिस बुलाओ',
      'hospital': 'अस्पताल चाहिए',
      'lost': 'मैं खो गया हूँ',
      'tourist': 'मैं एक पर्यटक हूँ',
      'no_local_language': 'मुझे स्थानीय भाषा नहीं आती',
      'show_id': 'कृपया मेरी आईडी दिखाएं',
      'call_emergency': 'कृपया आपातकालीन नंबर पर कॉल करें',
    },
    'ta': {
      'help': 'உதவி!',
      'emergency': 'அவசரநிலை!',
      'police': 'காவல்துறையை அழைக்கவும்',
      'hospital': 'மருத்துவமனை தேவை',
      'lost': 'நான் தொலைந்து விட்டேன்',
      'tourist': 'நான் ஒரு சுற்றுலா பயணி',
      'no_local_language': 'எனக்கு உள்ளூர் மொழி தெரியாது',
      'show_id': 'தயவுசெய்து என் அடையாள அட்டையைக் காட்டுங்கள்',
      'call_emergency': 'தயவுசெய்து அவசர எண்ணுக்கு அழைக்கவும்',
    },
    'te': {
      'help': 'సహాయం!',
      'emergency': 'అత్యవసరం!',
      'police': 'పోలీసులను పిలవండి',
      'hospital': 'ఆసుపత్రి కావాలి',
      'lost': 'నేను దారి తప్పాను',
      'tourist': 'నేను ఒక పర్యాటకుడను',
      'no_local_language': 'నాకు స్థానిక భాష రాదు',
      'show_id': 'దయచేసి నా గుర్తింపు చూపించండి',
      'call_emergency': 'దయచేసి అత్యవసర నంబర్‌కు కాల్ చేయండి',
    },
    'kn': {
      'help': 'ಸಹಾಯ!',
      'emergency': 'ತುರ್ತು!',
      'police': 'ಪೊಲೀಸರನ್ನು ಕರೆಯಿರಿ',
      'hospital': 'ಆಸ್ಪತ್ರೆ ಬೇಕು',
      'lost': 'ನಾನು ದಾರಿ ತಪ್ಪಿದ್ದೇನೆ',
      'tourist': 'ನಾನು ಪ್ರವಾಸಿ',
      'no_local_language': 'ನನಗೆ ಸ್ಥಳೀಯ ಭಾಷೆ ಗೊತ್ತಿಲ್ಲ',
      'show_id': 'ದಯವಿಟ್ಟು ನನ್ನ ಗುರುತಿನ ಚೀಟಿ ತೋರಿಸಿ',
      'call_emergency': 'ದಯವಿಟ್ಟು ತುರ್ತು ಸಂಖ್ಯೆಗೆ ಕರೆ ಮಾಡಿ',
    },
    'ml': {
      'help': 'സഹായം!',
      'emergency': 'അടിയന്തരാവസ്ഥ!',
      'police': 'പോലീസിനെ വിളിക്കുക',
      'hospital': 'ആശുപത്രി വേണം',
      'lost': 'ഞാൻ വഴി തെറ്റി',
      'tourist': 'ഞാൻ ഒരു വിനോദസഞ്ചാരിയാണ്',
      'no_local_language': 'എനിക്ക് പ്രാദേശിക ഭാഷ അറിയില്ല',
      'show_id': 'ദയവായി എന്റെ ഐഡി കാണിക്കുക',
      'call_emergency': 'ദയവായി അടിയന്തിര നമ്പറിലേക്ക് വിളിക്കുക',
    },
    'gu': {
      'help': 'મદદ!',
      'emergency': 'કટોકટી!',
      'police': 'પોલીસને બોલાવો',
      'hospital': 'હોસ્પિટલ જોઈએ',
      'lost': 'હું ખોવાઈ ગયો છું',
      'tourist': 'હું પ્રવાસી છું',
      'no_local_language': 'મને સ્થાનિક ભાષા આવડતી નથી',
      'show_id': 'કૃપા કરીને મારી આઈડી બતાવો',
      'call_emergency': 'કૃપા કરીને કટોકટીના નંબર પર કૉલ કરો',
    },
    'mr': {
      'help': 'मदत!',
      'emergency': 'आणीबाणी!',
      'police': 'पोलिसांना बोलवा',
      'hospital': 'रुग्णालय हवे',
      'lost': 'मी हरवलो आहे',
      'tourist': 'मी पर्यटक आहे',
      'no_local_language': 'मला स्थानिक भाषा येत नाही',
      'show_id': 'कृपया माझा ओळखपत्र दाखवा',
      'call_emergency': 'कृपया आणीबाणीच्या नंबरवर कॉल करा',
    },
    'bn': {
      'help': 'সাহায্য!',
      'emergency': 'জরুরি!',
      'police': 'পুলিশ ডাকুন',
      'hospital': 'হাসপাতাল দরকার',
      'lost': 'আমি হারিয়ে গেছি',
      'tourist': 'আমি একজন পর্যটক',
      'no_local_language': 'আমি স্থানীয় ভাষা জানি না',
      'show_id': 'অনুগ্রহ করে আমার আইডি দেখান',
      'call_emergency': 'অনুগ্রহ করে জরুরি নম্বরে কল করুন',
    },
    'pa': {
      'help': 'ਮਦਦ!',
      'emergency': 'ਐਮਰਜੈਂਸੀ!',
      'police': 'ਪੁਲਿਸ ਨੂੰ ਕਾਲ ਕਰੋ',
      'hospital': 'ਹਸਪਤਾਲ ਚਾਹੀਦਾ ਹੈ',
      'lost': 'ਮੈਂ ਗੁੰਮ ਹੋ ਗਿਆ ਹਾਂ',
      'tourist': 'ਮੈਂ ਇੱਕ ਸੈਲਾਨੀ ਹਾਂ',
      'no_local_language': 'ਮੈਨੂੰ ਸਥਾਨਕ ਭਾਸ਼ਾ ਨਹੀਂ ਆਉਂਦੀ',
      'show_id': 'ਕਿਰਪਾ ਕਰਕੇ ਮੇਰੀ ਆਈਡੀ ਦਿਖਾਓ',
      'call_emergency': 'ਕਿਰਪਾ ਕਰਕੇ ਐਮਰਜੈਂਸੀ ਨੰਬਰ ਤੇ ਕਾਲ ਕਰੋ',
    },
    'or': {
      'help': 'ସାହାଯ୍ୟ!',
      'emergency': 'ଜରୁରୀକାଳୀନ!',
      'police': 'ପୋଲିସ ଡାକନ୍ତୁ',
      'hospital': 'ଡାକ୍ତରଖାନା ଦରକାର',
      'lost': 'ମୁଁ ହଜିଯାଇଛି',
      'tourist': 'ମୁଁ ପର୍ଯ୍ୟଟକ',
      'no_local_language': 'ମୁଁ ସ୍ଥାନୀୟ ଭାଷା ଜାଣି ନାହିଁ',
      'show_id': 'ଦୟାକରି ମୋର ପରିଚୟପତ୍ର ଦେଖାନ୍ତୁ',
      'call_emergency': 'ଦୟାକରି ଜରୁରୀକାଳୀନ ନମ୍ବରରେ ଫୋନ କରନ୍ତୁ',
    },
  };

  // Getters
  Locale get currentLocale => _currentLocale;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  
  static Map<String, Map<String, String>> get supportedLanguages => _supportedLanguages;
  static List<String> get supportedLanguageCodes => _supportedLanguages.keys.toList();

  TranslationService() {
    _loadSavedLanguage();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Load saved language from preferences
  Future<void> _loadSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLanguage = prefs.getString(_languageKey) ?? 'en';
      
      if (_supportedLanguages.containsKey(savedLanguage)) {
        _currentLocale = Locale(savedLanguage);
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading saved language: $e');
      }
    }
  }

  // Change language
  Future<bool> changeLanguage(String languageCode) async {
    try {
      _setLoading(true);
      _setError(null);

      if (!_supportedLanguages.containsKey(languageCode)) {
        _setError('Language not supported');
        _setLoading(false);
        return false;
      }

      _currentLocale = Locale(languageCode);
      
      // Save to preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, languageCode);

      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setLoading(false);
      _setError('Error changing language: $e');
      return false;
    }
  }

  // Get language display name
  String getLanguageDisplayName(String languageCode) {
    final language = _supportedLanguages[languageCode];
    if (language != null) {
      return '${language['flag']} ${language['nativeName']} (${language['name']})';
    }
    return languageCode;
  }

  // Get emergency phrase
  String getEmergencyPhrase(String phraseKey, {String? languageCode}) {
    final lang = languageCode ?? _currentLocale.languageCode;
    final phrases = _emergencyPhrases[lang];
    
    if (phrases != null && phrases.containsKey(phraseKey)) {
      return phrases[phraseKey]!;
    }
    
    // Fallback to English
    return _emergencyPhrases['en']?[phraseKey] ?? phraseKey;
  }

  // Get all emergency phrases for current language
  Map<String, String> getCurrentEmergencyPhrases() {
    return _emergencyPhrases[_currentLocale.languageCode] ?? _emergencyPhrases['en']!;
  }

  // Get all emergency phrases for specific language
  Map<String, String> getEmergencyPhrasesForLanguage(String languageCode) {
    return _emergencyPhrases[languageCode] ?? _emergencyPhrases['en']!;
  }

  // Get supported locales for Flutter
  List<Locale> getSupportedLocales() {
    return _supportedLanguages.keys.map((code) => Locale(code)).toList();
  }

  // Check if language is supported
  bool isLanguageSupported(String languageCode) {
    return _supportedLanguages.containsKey(languageCode);
  }

  // Get language info
  Map<String, String>? getLanguageInfo(String languageCode) {
    return _supportedLanguages[languageCode];
  }

  // Detect device language and use if supported
  Future<void> useDeviceLanguageIfSupported() async {
    try {
      final deviceLocale = WidgetsBinding.instance.platformDispatcher.locale;
      final deviceLanguageCode = deviceLocale.languageCode;
      
      if (isLanguageSupported(deviceLanguageCode)) {
        await changeLanguage(deviceLanguageCode);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error detecting device language: $e');
      }
    }
  }

  // Voice command phrases (for potential voice recognition)
  Map<String, List<String>> getVoiceCommandPhrases() {
    final languageCode = _currentLocale.languageCode;
    
    // Return trigger phrases for voice commands in current language
    switch (languageCode) {
      case 'hi':
        return {
          'help': ['मदद', 'सहायता', 'बचाओ'],
          'emergency': ['आपातकाल', 'इमरजेंसी', 'तुरंत मदद'],
          'police': ['पुलिस', 'पुलिस बुलाओ'],
          'hospital': ['अस्पताल', 'डॉक्टर', 'मेडिकल'],
        };
      case 'ta':
        return {
          'help': ['உதவி', 'காப்பாற்றுங்கள்'],
          'emergency': ['அவசரநிலை', 'உடனடி உதவி'],
          'police': ['காவல்துறை', 'போலீஸ்'],
          'hospital': ['மருத்துவமனை', 'டாக்டர்'],
        };
      default:
        return {
          'help': ['help', 'assistance', 'save me'],
          'emergency': ['emergency', 'urgent help', 'mayday'],
          'police': ['police', 'call police', 'cops'],
          'hospital': ['hospital', 'doctor', 'medical'],
        };
    }
  }

  // Common tourist phrases
  Map<String, String> getCommonTouristPhrases() {
    final languageCode = _currentLocale.languageCode;
    
    const commonPhrases = {
      'en': {
        'thank_you': 'Thank you',
        'please': 'Please',
        'excuse_me': 'Excuse me',
        'how_much': 'How much?',
        'where_is': 'Where is...?',
        'bathroom': 'Where is the bathroom?',
        'food': 'I want food',
        'water': 'I need water',
        'hotel': 'Where is my hotel?',
        'taxi': 'I need a taxi',
        'airport': 'I need to go to airport',
        'train_station': 'Where is the train station?',
        'bus_stop': 'Where is the bus stop?',
        'atm': 'Where is the ATM?',
        'pharmacy': 'Where is the pharmacy?',
      },
      'hi': {
        'thank_you': 'धन्यवाद',
        'please': 'कृपया',
        'excuse_me': 'माफ कीजिए',
        'how_much': 'कितना पैसा?',
        'where_is': 'कहाँ है...?',
        'bathroom': 'बाथरूम कहाँ है?',
        'food': 'मुझे खाना चाहिए',
        'water': 'मुझे पानी चाहिए',
        'hotel': 'मेरा होटल कहाँ है?',
        'taxi': 'मुझे टैक्सी चाहिए',
        'airport': 'मुझे एयरपोर्ट जाना है',
        'train_station': 'रेल्वे स्टेशन कहाँ है?',
        'bus_stop': 'बस स्टॉप कहाँ है?',
        'atm': 'एटीएम कहाँ है?',
        'pharmacy': 'दवाखाना कहाँ है?',
      },
      // Add more languages as needed
    };

    return commonPhrases[languageCode] ?? commonPhrases['en']!;
  }

  // Format text with current locale
  String formatText(String key, {Map<String, dynamic>? args}) {
    // This would typically use the generated l10n files
    // For now, returning the key
    return key;
  }

  // Get text direction for current language
  TextDirection get textDirection {
    // Most Indian languages use LTR, but this can be extended for RTL languages
    switch (_currentLocale.languageCode) {
      case 'ar': // Arabic (if added later)
      case 'ur': // Urdu (if added later)
        return TextDirection.rtl;
      default:
        return TextDirection.ltr;
    }
  }

  // Get appropriate font family for current language
  String get fontFamily {
    switch (_currentLocale.languageCode) {
      case 'hi':
      case 'mr':
        return 'NotoSansDevanagari';
      case 'ta':
        return 'NotoSansTamil';
      case 'te':
        return 'NotoSansTelugu';
      case 'kn':
        return 'NotoSansKannada';
      case 'ml':
        return 'NotoSansMalayalam';
      case 'gu':
        return 'NotoSansGujarati';
      case 'bn':
        return 'NotoSansBengali';
      case 'pa':
        return 'NotoSansGurmukhi';
      case 'or':
        return 'NotoSansOriya';
      default:
        return 'Roboto';
    }
  }
}
