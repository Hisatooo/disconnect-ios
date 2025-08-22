//
//  Item.swift
//  disconnect
//
//  Created by 牛嶋　叶志朗 on 2025/08/23.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
