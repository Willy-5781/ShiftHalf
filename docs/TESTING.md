# v1.0.0 驗收紀錄 / Verification

**2026-12-27 · macOS 27.3 (26C62) · Apple M5 Pro (Mac17,13) · arm64 · Swift 6.4.2**

| 項目 / Check | 結果 / Result |
| --- | --- |
| 行為一致性 / Behavior parity | `Sources/Engine.swift` 與原版 ShiftZhuyin 1.1 的輸入與 App 篩選規則逐位元組一致。The original key and app filters are byte-identical. |
| 鍵盤規則 / Event rules | 197,625 checks passed. All 26 A–Z keys, Shift variants, repeat, key up, modifier combinations and game policy cases. |
| 原生注音整合 / Native IME integration | An AppKit window using Apple Traditional Zhuyin returned the baseline `ＭＢＰ`, then produced `MBP`, all 26 ASCII capitals, `中文MBP，中文。`, `MBP中文`, and `，。！？` with conversion. |
| 封裝後跨 App / Extracted release in another app | Tested with just TextEdit authorized, with the original utility temporarily stopped. The actual release bundle produced `MBP，。` in TextEdit. Subsequent unshifted keys showed Zhuyin composition after `MBP`. The temporary TextEdit authorization was removed, and the original utility was relaunched. |
| 介面 / Interface | The extracted build opened its typing test in both English and Traditional Chinese. The English window produced `MBP，。`. |
| 轉換開關 / Conversion switch | The extracted bundle honored a saved disabled preference at launch and installed no event tap. The temporary test preference was removed afterward. |
| 快捷鍵 / Shortcuts | Command–A was exercised in the temporary TextEdit document. Exhaustive modifier checks include Command–Shift, Control–Shift, Option–Shift, Fn and unmodified keys. |
| 遊戲與相容性 / Compatibility | Game-category exclusions, known game launchers, per-app exclusion, and ordinary app rules passed automated checks. No gameplay session was run. |
| 背景用量 / Resources | Activity is driven by foreground and input-source notifications. The tap is scoped to one app and skips unrelated events before it queries context. An idle sample of the release reported about 29 MB physical footprint with the typing window open and 0.0% CPU in `ps`. |
| 隱私 / Privacy | Source review checked reads, writes, logs and APIs. `lsof` found no network sockets in the sampled release process. No bundled dependencies, network client, text logging, or clipboard calls. |
| 發布完整性 / Distribution | ZIP unpacked successfully and passed SHA-256 and strict codesign validation. Gatekeeper returned rejected. The bundle has an ad hoc signature and no notarization ticket. A distribution check flagged both. A clean rebuild from the source ZIP produced a byte-identical executable. |
| SIP | Enabled throughout verification. |

## 已知限制與後續 / Known limitations and follow-up

- 現有 App 註冊登入項目的流程仍使用原本的 `SMAppService.mainApp`。v1.0.0 的跨登出與重新登入測試尚未執行。The existing system login registration path is retained. A full logout/login cycle remains untested for this bundle.
- App 自訂的純 Shift 加字母快捷鍵可能受影響。部分網頁及自訂欄位不對輔助使用 API 公開可辨識的文字角色。可按 App 排除。Custom Shift-letter shortcuts and nonstandard text fields may behave differently. Per-app exclusion is available.
- 尚未實測第三方遊戲、其他 OS 版本、非 ANSI 佈局與長時間高頻輸入。Gameplay, other macOS versions, non-ANSI layouts, and extended high-rate input remain untested.
- 公開 GitHub ZIP 採 Developer ID 簽署與 Apple 公證後，需重新打包、計算校驗值，並做全新下載的 Gatekeeper 驗收。A Developer ID and notarized build would need a new archive, checksum, and clean-download acceptance test.
