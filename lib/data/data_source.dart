import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// データの取得先（REQ-VET-028：本番へは、この差し替えだけで移る）。
///
/// - モック：[LocalDataSource]（端末内に保存）
/// - モック（テスター間でデータ共有）：FirestoreDataSource を追加して差し替える（README 参照）
/// - 本番：基本設計で決めるサーバーの API を呼ぶ実装に差し替える
abstract class DataSource {
  Future<Map<String, dynamic>?> load();
  Future<void> save(Map<String, dynamic> json);
  Future<void> clear();
}

class LocalDataSource implements DataSource {
  static const _key = 'vetmock.state.v1';

  @override
  Future<Map<String, dynamic>?> load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_key);
    if (s == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(s) as Map);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Map<String, dynamic> json) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(json));
  }

  @override
  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}
