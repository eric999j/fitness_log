import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'domain.dart';

class AppRepository {
  const AppRepository._();

  static const _profileKey = 'body_fat_profile_v1';
  static const _recordsKey = 'body_fat_records_v1';

  static Future<(Profile?, List<Measurement>)> load() async {
    final preferences = await SharedPreferences.getInstance();
    Profile? profile;
    final profileJson = preferences.getString(_profileKey);
    if (profileJson != null) {
      profile = Profile.fromJson(
        jsonDecode(profileJson) as Map<String, Object?>,
      );
    }

    final recordsJson = preferences.getString(_recordsKey);
    final records = recordsJson == null
        ? <Measurement>[]
        : (jsonDecode(recordsJson) as List<Object?>)
              .map(
                (item) => Measurement.fromJson(item! as Map<String, Object?>),
              )
              .toList();
    records.sort((left, right) {
      final date = right.date.compareTo(left.date);
      return date == 0 ? right.id.compareTo(left.id) : date;
    });
    return (profile, records);
  }

  static Future<void> saveProfile(Profile profile) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  static Future<void> saveRecords(List<Measurement> records) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _recordsKey,
      jsonEncode(records.map((record) => record.toJson()).toList()),
    );
  }

  static Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_profileKey);
    await preferences.remove(_recordsKey);
  }
}
