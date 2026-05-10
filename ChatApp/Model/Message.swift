//
//  Message.swift
//  ChatApp
//
//  Created by Tobias Fu on 5/7/26.
//

import Foundation

struct Message: Identifiable, Codable, Equatable {
    let messageId: String
    let senderId: String
    let senderName: String
    let text: String
    let timestamp: Int64
    
    var id: String { messageId }
}

#if DEBUG
extension Message {
    static let sampleBlue = Message(
        messageId: "1", senderId: "blue", senderName: "Blue",
        text: "Hey!", timestamp: 0
    )
    static let sampleRed = Message(
        messageId: "2", senderId: "red", senderName: "Red",
        text: "What's up?", timestamp: 1
    )
}

extension [Message] {
    static let sampleList: [Message] = [.sampleBlue, .sampleRed, .sampleBlue]
}
#endif
                                                                                                                                                  

