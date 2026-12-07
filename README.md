# Fitness Log Flutter 示範

依規格實作的離線示範，包含首次設定、男女與年齡判讀、量測條件、體組成計算、紀錄、按日聚合、不同量測方法分流、趨勢摘要與本機儲存。

## 環境

- Flutter Stable 3.50.2
- Dart 3.14.2
- Android SDK（只在輸出 APK 時需要）
- Chrome（Web 示範）

若要從零建立名稱相同的專案，可先執行：

```powershell
flutter create fitness_log
cd fitness_log
```

本資料夾已是完成後的 `fitness_log`，不需要再次執行 `flutter create`。

## 在 Chrome 啟動

```powershell
cd fitness_log
flutter pub get
flutter run -d chrome
```

## 執行檢查

```powershell
cd fitness_log
flutter analyze
flutter test
```

## 輸出 APK

```powershell
cd fitness_log
flutter clean
flutter pub get
flutter build apk --release
```

輸出檔案：

```text
build\app\outputs\flutter-apk\app-release.apk
```

## 輸出 Web Release

```powershell
cd fitness_log
flutter build web --release
```

輸出資料夾：

```text
build\web
```

## 資料與限制

- 個人設定與量測紀錄使用 `shared_preferences` 儲存在裝置本機。
- 不連網、不要求帳號，不包含 CSV 匯入、匯出或分享。
- 成人分類只套用 20–79 歲；10–19 與 80–90 歲仍可紀錄，但不外推成人分類。
- 不同體脂量測方式分開建立體脂趨勢。
- 同一天多筆會保留原始資料，摘要先按日聚合。
- 體脂率以百分點百分之一保存，可保留 0.25% 類型的驗收向量；畫面預設顯示 1 位小數。
- 本程式僅供一般追蹤與參考，不提供醫療診斷或飲食／訓練處方。
