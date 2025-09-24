// UIStateModel.swift
import Foundation
import Combine

@MainActor
class UIStateModel: ObservableObject {
    /// この値がtrueのとき、タブバーが非表示になります
    @Published var isTabBarHidden = false
}
