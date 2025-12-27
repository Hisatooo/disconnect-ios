// DeviceActivityName+Extensions.swift
import DeviceActivity


//monitor extension とアプリ本体で変数を共有．これつかってアプリロックの情報を渡す？
extension DeviceActivityName {
    static let scheduled = DeviceActivityName("scheduled")
    static let manual = DeviceActivityName("manual")
}

extension DeviceActivityEvent.Name {
    static let activity = DeviceActivityEvent.Name("activity")
}
