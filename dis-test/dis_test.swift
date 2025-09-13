//
//  dis_test.swift
//  dis-test
//
//  Created by 牛嶋　叶志朗 on 2025/09/14.
//

import AppIntents

struct dis_test: AppIntent {
    static var title: LocalizedStringResource { "dis-test" }
    
    func perform() async throws -> some IntentResult {
        return .result()
    }
}
