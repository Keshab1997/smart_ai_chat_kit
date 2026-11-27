import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiQuotaController extends ChangeNotifier {
  static const String _kDayKey = 'ai_quota.day_stamp';
  static const String _kUsedKey = 'ai_quota.used_today';
  static const String _kBonusKey = 'ai_quota.bonus_credits';
  static const String _kUnlimitedKey = 'ai_quota.is_unlimited';

  final SharedPreferences _prefs;
  final int dailyFreeLimit;
  final DateTime Function() _now;

  String _dayStamp = '';
  int _usedToday = 0;
  int _bonusCredits = 0;
  bool _isUnlimited = false;

  AiQuotaController._({
    required SharedPreferences prefs,
    required this.dailyFreeLimit,
    required DateTime Function() now,
  })  : _prefs = prefs,
        _now = now {
    _loadAndRolloverIfNeeded();
  }

  static Future<AiQuotaController> create({
    SharedPreferences? prefs,
    int dailyFreeLimit = 5,
    DateTime Function()? now,
  }) async {
    final resolvedPrefs = prefs ?? await SharedPreferences.getInstance();
    return AiQuotaController._(
      prefs: resolvedPrefs,
      dailyFreeLimit: dailyFreeLimit < 0 ? 0 : dailyFreeLimit,
      now: now ?? DateTime.now,
    );
  }

  int get usedToday {
    _ensureCurrentDay();
    return _usedToday;
  }

  int get bonusCredits => _bonusCredits;
  bool get isUnlimited => _isUnlimited;

  int get remainingRequests {
    _ensureCurrentDay();
    if (_isUnlimited) return 999999;
    final freeLeft =
        (dailyFreeLimit - _usedToday).clamp(0, dailyFreeLimit).toInt();
    return freeLeft + _bonusCredits;
  }

  bool get canMakeRequest => _isUnlimited || remainingRequests > 0;

  String _computeDayStamp() {
    final d = _now();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  void _loadAndRolloverIfNeeded() {
    final currentStamp = _computeDayStamp();
    final savedStamp = _prefs.getString(_kDayKey);
    _bonusCredits = _prefs.getInt(_kBonusKey) ?? 0;
    _isUnlimited = _prefs.getBool(_kUnlimitedKey) ?? false;
    if (savedStamp == currentStamp) {
      _dayStamp = currentStamp;
      _usedToday = _prefs.getInt(_kUsedKey) ?? 0;
    } else {
      _dayStamp = currentStamp;
      _usedToday = 0;
      _prefs.setString(_kDayKey, currentStamp);
      _prefs.setInt(_kUsedKey, 0);
    }
  }

  void _ensureCurrentDay() {
    final currentStamp = _computeDayStamp();
    if (_dayStamp != currentStamp) {
      _dayStamp = currentStamp;
      _usedToday = 0;
      _prefs.setString(_kDayKey, currentStamp);
      _prefs.setInt(_kUsedKey, 0);
    }
  }

  Future<bool> consumeOne() async {
    _ensureCurrentDay();
    if (_isUnlimited) return true;
    if (_usedToday < dailyFreeLimit) {
      _usedToday += 1;
      await _prefs.setInt(_kUsedKey, _usedToday);
      notifyListeners();
      return true;
    }
    if (_bonusCredits > 0) {
      _bonusCredits -= 1;
      await _prefs.setInt(_kBonusKey, _bonusCredits);
      notifyListeners();
      return true;
    }
    notifyListeners();
    return false;
  }

  Future<void> grantRewardedCredits(int count) async {
    if (count <= 0) return;
    _bonusCredits += count;
    await _prefs.setInt(_kBonusKey, _bonusCredits);
    notifyListeners();
  }

  Future<void> setUnlimited(bool value) async {
    if (_isUnlimited == value) return;
    _isUnlimited = value;
    await _prefs.setBool(_kUnlimitedKey, value);
    notifyListeners();
  }
}
