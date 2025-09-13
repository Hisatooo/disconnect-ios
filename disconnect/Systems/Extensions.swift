// DeviceActivityExtensions.swift (新規作成)

import Foundation
import DeviceActivity

// このファイルはアプリ本体とMonitorExtentionの両方のターゲットに含める

extension DeviceActivityName {
    static let main = Self("main")
}

extension DeviceActivityEvent.Name {
    static let activity = Self("activity")
}
