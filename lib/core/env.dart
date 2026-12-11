/// 環境の切り替え（要件 6章：モック・検証・本番をビルド時の設定で切り替える）
///
/// ビルド例：
///   flutter build apk --dart-define=APP_ENV=mock   … モック（シナリオ操作パネルあり）
///   flutter build apk --dart-define=APP_ENV=prod   … 本番（パネル・モック表示は含まれない）
///
/// [isMock] は const のため、本番ビルドではモック専用コードがツリーシェイキングで除かれる
/// （REQ-VET-024-AC02：本番用のビルドにシナリオ操作パネルを含めない）。
const String appEnv = String.fromEnvironment('APP_ENV', defaultValue: 'mock');
const bool isMock = appEnv == 'mock';
