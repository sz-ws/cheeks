<div align="center">

<img src="docs/images/icon.png" width="128" height="128" alt="Cheeks 圖示：臉頰鼓起的白色倉鼠">

# Cheeks

**選單列的所有圖示，收在往下展開的一塊區域。** 點倉鼠，再點圖示，開啟原本的選單。

選單列放不下時，macOS 會把多出的圖示藏到瀏海後方。Cheeks 讓它們全部看得到，少用的圖示可以收起，不佔選單列。

[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-3b82f6?style=flat-square)](LICENSE)
[![macOS 27](https://img.shields.io/badge/runs%20on-macOS%2027-000000?style=flat-square&logo=apple&logoColor=white)](#現況)
[![Swift 6.4](https://img.shields.io/badge/Swift-6.4-f05138?style=flat-square&logo=swift&logoColor=white)](#從原始碼建置)
[![No network](https://img.shields.io/badge/network-none-555555?style=flat-square)](#權限)

[English](README.md) · [繁體中文](README.zh-TW.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/shelf-zh-TW-dark.png">
  <img src="docs/images/shelf-zh-TW-light.png" width="480" alt="展開區：最上面一列是選單列的圖示，下方是十個收起的圖示，底部寫著「收起 10 個」">
</picture>

<sub>展開區由 Cheeks 繪製。周圍的選單列與桌布為示意，玻璃材質以單色代替。</sub>

</div>

> [!IMPORTANT]
> 僅支援 macOS 27。[下載最新版本](https://github.com/sz-ws/cheeks/releases/latest)，解壓縮後把 Cheeks 移到「應用程式」。

## 功能

- **看到所有圖示。** 展開區最上面一列就是選單列，圖示與順序都相同。下方是收起的圖示，包括 macOS 因空間不足而藏起的，以及你自己收起的。
- **直接開啟。** 點展開區上的圖示，開啟的選單或視窗與在選單列上點選時相同。
- **整理選單列。** 開啟整理後，選單列只留下最上面一列的圖示。詳見[整理的做法](#整理的做法)。
- **看臉頰知道數量。** 收起的圖示越多，倉鼠的臉頰越鼓，12 個全滿。

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hamster-dark.png">
  <img src="docs/images/hamster-light.png" width="482" alt="收起 0、3、6、9、12 個以上圖示時的倉鼠，臉頰逐漸鼓起">
</picture>
</div>

## 現況

| | |
|---|---|
| **macOS** | 僅支援 27。在一台有瀏海、執行 macOS 27.4 的 Mac 上開發與使用 |
| **外接螢幕** | 未測試。Cheeks 讀取主要螢幕的選單列 |
| **下載** | [最新版本](https://github.com/sz-ws/cheeks/releases/latest)，已簽署並經 Apple 公證。僅支援 Apple 晶片 |
| **語言** | 繁體中文與英文，跟隨系統語言 |

## 使用

| 操作 | 結果 |
|---|---|
| 點倉鼠，或按 ⌥⌘B | 展開或收起 |
| 點展開區上的圖示 | 開啟該 App 的選單或視窗 |
| 把圖示拖到最上面一列 | 留在選單列，這一列以外的圖示收起 |
| 把最上面一列的圖示往下拖 | 收起 |
| 在最上面一列左右拖 | 調整選單列的順序 |
| ⌥ 加點倉鼠 | 開啟或關閉整理 |
| 右鍵或 ⌃ 加點倉鼠 | 設定、整理、結束 |
| 右鍵點展開區上的圖示 | 放到選單列或收起、置頂、從展開區隱藏、開啟 App、在 Finder 中顯示 |

展開後可以只用鍵盤：直接輸入名稱搜尋，以方向鍵與 Return 選取，或按 ⌘1 至 ⌘9 開啟前九個圖示，收起的排在前面。Esc 回到上一步。快速鍵可在設定中更改或移除，登入時開啟也在設定中。

收起圖示不動用滑鼠。調整順序則需要，因為 macOS 只提供 ⌘ 拖曳一種方式：Cheeks 等到滑鼠與鍵盤都靜止後代為拖曳，需一至數秒。時鐘與控制中心的位置由 macOS 固定。

## 整理的做法

「系統設定 › 選單列」為每個 App 的圖示提供一個開關。Cheeks 關閉開關來收起圖示，重新開啟來放回，因此收起的 App 在系統設定中顯示為關閉。首次開啟整理時，保留倉鼠右側的圖示，之後以展開區最上面一列為準。

**會變更的內容。** 一個檔案中的一個值：`~/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist` 的 `trackedApplications` 清單，經由 macOS 的偏好設定服務寫入。

- 切換所收起 App 的 `isAllowed`。
- 若開關只連到某個 App 的另一份複本，對使用中的這一份無效，Cheeks 會在該 App 的紀錄中補上使用中這一份的 bundle id。補上的內容會保留。

**不會變更的內容。**

- 你自己關閉的 App。Cheeks 關閉每個開關前先記下，之後只開啟記下的項目。
- 電池、Wi-Fi 等由 macOS 繪製的圖示。要隱藏請到系統設定。
- 檔案中的其他內容。清單格式無法辨識時，Cheeks 停止整理，不寫入任何內容。

**何時恢復。** 關閉整理或結束 Cheeks 時，記下的開關全部重新開啟，以 `kill` 結束程序時亦同。當機或強制結束後，圖示在下次開啟 Cheeks 時恢復。若有圖示未能放回，Cheeks 會告知，可到「系統設定 › 選單列」開啟。

整理期間在系統設定重新開啟某個 App，該圖示會留在選單列。

## 隱藏「覆蓋系統與App防護」提示

macOS 27.3 起，App 使用這項權限時會出現即時動態，即時動態消失後則留下選單列圖示。設定中有兩個獨立的開關，預設關閉，只對勾選的 App 有效。

- **即時動態**：等同「系統設定 › 隱私權與安全性 › 覆蓋系統與App防護」中各 App 的「即時動態」開關。Cheeks 寫入同一份清單：`com.apple.universalaccess` 的 `APIUsageLiveActivityHiddenClients`。
- **圖示**：macOS 不提供關閉的方式。Cheeks 改用上述 `trackedApplications` 清單，必要時為繪製圖示的 `com.apple.accessibility.AXVisualSupportAgent` 補上一筆紀錄，補上的紀錄會保留。這個圖示代表所有 App，因此只要有一個使用中的 App 未勾選，圖示就會留下。

這些提示用來告知哪些 App 能控制這部 Mac，只勾選認得的 App。關閉開關或結束 Cheeks 時恢復原狀。在系統設定重新開啟的項目，Cheeks 不會再隱藏。

## 權限

**輔助使用**：讀取選單列上有哪些圖示、代為按下圖示、代為拖曳排序。macOS 27.3 的位置是「系統設定 › 隱私權與安全性 › 覆蓋系統與App防護」，先前稱為「輔助使用」。macOS 會警告 Cheeks 能控制這部 Mac，權限範圍確實這麼大，Cheeks 只用於選單列。

**檔案**：首次整理時，macOS 會請你選取上述的 `group.com.apple.controlcenter.plist`。權限僅限這個檔案。未授權時展開區照常使用，整理維持關閉。隱藏防護提示時，另需選取 `~/Library/Preferences/com.apple.universalaccess.plist`，用來得知哪些 App 正在使用權限。

Cheeks 不要求螢幕錄製權限，不收集資料。下載的發行版每天向 GitHub 查詢一次新版本，可在設定中關閉，此外不連網。自行建置的版本完全不連網。紀錄檔只寫數量與狀態，不寫 App 名稱。

## 從原始碼建置

需要 macOS 27、Xcode 27 與 Swift 6.4，建置時下載一個套件：負責更新的 [Sparkle](https://sparkle-project.org)。

```sh
git clone https://github.com/sz-ws/cheeks && cd cheeks
./scripts/build-app.sh
```

完成後得到 `build/Cheeks.app`，拖入「應用程式」檔案夾後開啟。腳本不會安裝或啟動 App。

腳本以鑰匙圈中第一組 Apple Development 憑證簽署。沒有憑證時改用 ad-hoc 簽署，每次重新建置後都須重新授權。

| 變數 | 預設值 | 說明 |
|---|---|---|
| `VERSION` | `0.2.0` | Finder 顯示的版本 |
| `BUNDLE_ID` | `com.kuosuko.Cheeks` | App 的識別碼，macOS 依此記錄權限與設定 |

## 已知限制

- 展開區顯示 App 的圖示，不是選單列上的即時畫面，因此看不到監測數值或標記。
- 同一 App 的多個圖示共用一個開關，會一起收起或放回。
- 少數 App 沒有開關，圖示留在選單列。
- 快速鍵若與其他 App 重複，多半無法偵測，兩邊可能同時觸發。
- 開關清單的格式沒有 Apple 的公開文件，macOS 更新後可能改變。選單列提供給輔助使用的結構亦同。

## 常見問題

**滑鼠為什麼自己移動？** 你調整了選單列的順序，Cheeks 正在代為 ⌘ 拖曳。這時移動滑鼠不會造成問題。若滑鼠或鍵盤持續使用 30 秒，Cheeks 會放棄調整並告知。

**某個 App 在「系統設定 › 選單列」顯示為關閉，是 Cheeks 關的嗎？** 整理開啟中，且該圖示出現在展開區，即為 Cheeks 所關閉。關閉整理即可恢復。

**如何移除？** 先結束 Cheeks，讓所有開關恢復，再丟到垃圾桶。若在當機後直接刪除，請到「系統設定 › 選單列」開啟其餘 App。

**圖示可以連展開區都不顯示嗎？** 可以。右鍵點收起的圖示，選「從展開區隱藏」。設定中列出已隱藏的圖示，可隨時放回。

**為什麼是倉鼠？** 倉鼠把東西存在頰囊，需要時再拿出來。

## 開發

```sh
swift build
NO_COLOR=1 swift test
```

測試使用模擬的選單列與暫時的設定。另有一組預設關閉的測試會讀取真正的選單列，並印出找到的 App：`CHEEKS_LIVE=1 swift test --filter LiveBarTests`。

| 路徑 | 內容 |
|---|---|
| `Sources/Cheeks/` | App 主體：選單列圖示、快速鍵、選單，其他模組在此串接 |
| `Sources/CheeksModel/` | 共用型別、偏好設定、雙語文字 |
| `Sources/CheeksBar/` | 經由輔助使用讀取選單列、按下圖示 |
| `Sources/CheeksSwitches/` | 開關清單：檔案權限、讀寫、恢復用的紀錄 |
| `Sources/CheeksTidy/` | 決定哪些圖示離開選單列，拖曳排序 |
| `Sources/CheeksShelf/` | 展開區：版面、搜尋、鍵盤、拖曳 |
| `Sources/CheeksSettings/` | 設定與歡迎視窗 |
| `Sources/CheeksMark/` | 倉鼠，各處共用同一條路徑 |
| `scripts/build-app.sh` | 建置並簽署 `build/Cheeks.app` |
| `scripts/release.sh` | 製作發行版：Developer ID 簽署、公證、簽署更新清單。不上傳任何檔案 |
| `scripts/make-icon.sh` | 以倉鼠與 `Resources/icon-background.png` 產生 App 圖示 |

除錯用的兩個指令：

```sh
build/Cheeks.app/Contents/MacOS/Cheeks --dump
build/Cheeks.app/Contents/MacOS/Cheeks --self-check shelf.png --tidy
```

`--dump` 印出 Cheeks 讀到的圖示與開關，內含 App 名稱。`--self-check` 開啟展開區、存成 PNG 後關閉；加上 `--tidy` 時會實際整理選單列再還原。執行前先結束 Cheeks。

更新視窗不必等到真有更新才看得到：`--update-preview <檔案夾>` 將每個狀態存成 PNG，淺色與深色各一份。

提交修改前請先閱讀 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 授權

Apache-2.0（見 [LICENSE](LICENSE)）。
