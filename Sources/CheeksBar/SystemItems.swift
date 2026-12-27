// Names and SF Symbols for the icons macOS draws itself.
// The identifiers are the ones ControlCenter ships in 27.3. SF Symbols has no Bluetooth or AirDrop mark; those two are stand-ins.
import CheeksModel

struct SystemItem: Equatable {
    var name: String
    var symbol: String
}

enum SystemItems {
    static let menuExtraPrefix = "com.apple.menuextra."
    static let fallbackSymbol = "menubar.rectangle"

    static func menuExtra(_ identifier: String, label: String?) -> SystemItem {
        let key = String(identifier.dropFirst(identifier.hasPrefix(menuExtraPrefix) ? menuExtraPrefix.count : 0))
        if let known = menuExtras[key.lowercased()] { return known }
        // Labels carry live state after a comma: "Wi‑Fi, connected, 3 bars".
        let symbol = key.lowercased().hasPrefix("controlcenter-") ? "switch.2" : fallbackSymbol
        let spoken = label?.split(whereSeparator: { ",，、".contains($0) }).first.map(String.init)
        return SystemItem(name: spoken ?? key, symbol: symbol)
    }

    /// Apple icons that live in their own process and reach the bar like any third-party app.
    static func agent(_ bundleID: String) -> SystemItem? { agents[bundleID] }

    static let menuExtras: [String: SystemItem] = [
        "battery": SystemItem(name: tr("電池", "Battery"), symbol: "battery.100percent"),
        "wifi": SystemItem(name: "Wi-Fi", symbol: "wifi"),
        "bluetooth": SystemItem(name: tr("藍牙", "Bluetooth"), symbol: "dot.radiowaves.left.and.right"),
        "sound": SystemItem(name: tr("聲音", "Sound"), symbol: "speaker.wave.2.fill"),
        "focusmode": SystemItem(name: tr("專注模式", "Focus"), symbol: "moon.fill"),
        "now-playing": SystemItem(name: tr("播放中", "Now Playing"), symbol: "play.circle"),
        "controlcenter": SystemItem(name: tr("控制中心", "Control Center"), symbol: "switch.2"),
        "clock": SystemItem(name: tr("時鐘", "Clock"), symbol: "clock"),
        "screen-mirroring": SystemItem(name: tr("螢幕鏡像輸出", "Screen Mirroring"), symbol: "rectangle.on.rectangle"),
        "display": SystemItem(name: tr("顯示器", "Display"), symbol: "sun.max"),
        "keyboard-brightness": SystemItem(name: tr("鍵盤亮度", "Keyboard Brightness"), symbol: "light.max"),
        "airdrop": SystemItem(name: "AirDrop", symbol: "person.wave.2"),
        "user": SystemItem(name: tr("使用者切換", "User Switching"), symbol: "person.crop.circle"),
        "timer": SystemItem(name: tr("計時器", "Timer"), symbol: "timer"),
        "weather": SystemItem(name: tr("天氣", "Weather"), symbol: "cloud.sun.fill"),
        "facetime": SystemItem(name: "FaceTime", symbol: "video.fill"),
        "audiovideo": SystemItem(name: tr("相機與麥克風", "Camera and Microphone"), symbol: "mic.fill"),
        "energy-mode": SystemItem(name: tr("能源模式", "Energy Mode"), symbol: "bolt.fill"),
        "hearing": SystemItem(name: tr("聽力", "Hearing"), symbol: "ear"),
        "musicrecognition": SystemItem(name: tr("音樂辨識", "Music Recognition"), symbol: "shazam.logo"),
        "accessibility-shortcuts": SystemItem(name: tr("輔助使用快速鍵", "Accessibility Shortcuts"), symbol: "accessibility"),
        "voice-control": SystemItem(name: tr("語音控制", "Voice Control"), symbol: "waveform"),
        "vpn": SystemItem(name: "VPN", symbol: "network"),
        "timemachine": SystemItem(name: tr("時光機", "Time Machine"), symbol: "clock.arrow.circlepath"),
    ]

    static let agents: [String: SystemItem] = [
        "com.apple.TextInputMenuAgent": SystemItem(name: tr("輸入方式", "Input Menu"), symbol: "keyboard"),
        "com.apple.Passwords.MenuBarExtra": SystemItem(name: tr("密碼", "Passwords"), symbol: "key.fill"),
        "com.apple.Spotlight": SystemItem(name: "Spotlight", symbol: "magnifyingglass"),
        "com.apple.Siri": SystemItem(name: "Siri", symbol: "siri"),
        "com.apple.accessibility.AXVisualSupportAgent": SystemItem(name: tr("覆蓋系統與App防護", "System & App Protection Override"), symbol: "accessibility"),
        "com.apple.scriptmenu": SystemItem(name: tr("工序指令", "Scripts"), symbol: "applescript"),
    ]
}
