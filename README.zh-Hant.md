# ShiftHalf

![ShiftHalf app icon](docs/icon.png)

[English](README.md) · [隱私政策](PRIVACY.md) · [驗收紀錄](docs/TESTING.md)

使用 Apple 原生繁體注音時，按住 **Shift** 就能輸入半形大寫英文，例如 `MBP`。放開 Shift 後可繼續輸入中文，中文標點保留全形。

ShiftHalf 是用 Swift 撰寫的 Apple Silicon 選單列工具。建置最低版本為 macOS 13。v1.0.0 實測環境是 **macOS 27.3（26C62）、Apple M5 Pro（Mac17,13）**。各項測試及限制見驗收紀錄。

## 安裝

1. 從本專案的 Releases 下載 `ShiftHalf-v1.0.0-macOS-arm64.zip` 和 `SHA256SUMS.txt`。在下載目錄執行 `shasum -a 256 -c SHA256SUMS.txt` 驗證檔案。
2. 解壓縮，把 ShiftHalf 拖到「應用程式」後開啟。選單列會顯示 **⇧A**。可先選「打開試打視窗」，在工具內試用。
3. 在選單開啟權限設定。macOS 27.3 的名稱為「覆蓋系統與 App 防護」，macOS 27.0–27.2 為「裝置控制與資料取用」，較早版本為「輔助使用」。加入 ShiftHalf，若系統提供「選擇 App」，可先選需要的 App。按「重新檢查權限與輸入法」，在已授權的文字編輯器中切到 Apple 繁體注音，按住 Shift 輸入 M、B、P。

### 簽署與首次啟動

此 ZIP 使用 **ad hoc 簽署**。本機簽章驗證通過，Gatekeeper 評估拒絕。此版本沒有 Developer ID 簽署與 Apple 公證，macOS 可能阻擋下載的 App。可以依下文流程從審閱過的原始碼本機編譯。 [Apple 發布說明](https://developer.apple.com/macos/distribution/)

### 權限範圍

ShiftHalf 使用權限調整送往前景 App 的按鍵事件。macOS 27.3 可限定授權給個別 App。特定 App 或授權組合可能無法建立按鍵事件處理器。「控制整部 Mac 和所有 App」屬選用權限，可能讓 App 取得視窗、按鍵和私人資料的廣泛存取能力，請先在系統設定檢視授權範圍。 [Apple 授權說明](https://support.apple.com/zh-tw/149699)

## 使用

- 「啟用轉換」可隨時開關，設定會保留到下次啟動。「結束 ShiftHalf」會結束背景程序。
- 「登入時啟動」預設關閉。勾選後由 macOS 管理登入項目，系統可能要求額外核准。
- 「排除」可停用目前 App。工具會自動略過已知遊戲平台、遊戲類別及安全鍵盤輸入。內建常用打字 App 清單之外，須辨識到文字欄位才會轉換。
- Shift 單鍵、標點和其他修飾鍵組合（如 Command–Shift）沿用原行為。App 自訂的純 Shift 加字母快捷鍵可能受影響，可排除該 App。
- 大寫字母可能確認正在進行的注音組字。沒打完的音節可能以注音符號確認。按鍵以 ANSI A–Z 鍵位為準。倚天注音與其他輸入來源不在轉換範圍。

從舊版 ShiftZhuyin 換用時，請先關閉舊版的登入啟動並結束舊版，避免兩個工具同時處理。ShiftHalf 使用新 Bundle ID，須單獨授權。

## 編譯與測試

在 Apple Silicon Mac 以 `xcode-select --install` 安裝 Xcode Command Line Tools 後執行：

```sh
./Scripts/build.sh
open build/ShiftHalf.app
./Scripts/test.sh --unit
./Scripts/test.sh
./Scripts/package.sh
```

最佳化的 `arm64` App 會放在 `build/`，ZIP 和 SHA-256 校驗檔放在 `dist/`。整合測試需要桌面工作階段與 Apple 繁體注音，會短暫開啟獨立視窗。

- `Sources/` 是 App 和按鍵處理程式碼。
- `Resources/` 放置雙語資源、App 資訊及圖示。
- `Tests/` 和 `Scripts/` 放置測試及編譯工具。
- `docs/` 放置驗收紀錄與發布說明。

## 移除

1. 取消勾選「登入時啟動」，再選「結束 ShiftHalf」。
2. 在「系統設定 → 隱私權與安全性」的對應頁面移除 ShiftHalf 授權。
3. 將 ShiftHalf.app 移到垃圾桶。如需清除自己的偏好設定，以目前帳號執行 `defaults delete app.shifthalf.ShiftHalf`。

ShiftHalf 使用 macOS 標準 API，SIP 可保持啟用。

## 授權

MIT © 2026 Willy Lin（林其緯）。專案沒有隨附第三方函式庫、字型或圖像。編譯連結至 macOS 提供的 Apple SDK 框架。 [授權全文](LICENSE)
