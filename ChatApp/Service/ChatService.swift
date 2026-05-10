//
//  ChatService.swift
//  ChatApp
//
//  Created by Tobias Fu on 5/7/26.
//

import Foundation
import Playgrounds
import SwiftUI

extension EnvironmentValues {
    @Entry var chatService: any ChatServiceProtocol = ChatService()
}

// This would make it easy to swap out the baseURL
// with mocks / live / update it in the future
nonisolated struct Endpoints {
    var baseURL: URL
    var chatURL: URL { baseURL
        .appendingPathComponent("chat")
        .appendingPathComponent("messages")
    }
    static let live = Self(baseURL: URL(string: "https://notion-mobile-interview.fly.dev")!)
}

protocol ChatServiceProtocol {
    func fetchMessages(roomId: String) async throws -> [Message]
    func sendMessage(roomId: String, senderId: String, text: String) async throws -> Message
}


// this might be shared
// auth token -> used in the background and we might need Mutex
nonisolated final class ChatService: ChatServiceProtocol {
    private let endpoints = Endpoints.live
    private let session: URLSession
    private let decoder: JSONDecoder
    
    init(session: URLSession = .shared) {
        self.session = session
        self.decoder = JSONDecoder()
        self.decoder.keyDecodingStrategy = .convertFromSnakeCase
    }
        
    // create a generic method that handles URL query
    // and compose the response

    func fetchMessages(roomId: String) async throws -> [Message] {
        guard var components = URLComponents(
            url: endpoints.chatURL, resolvingAgainstBaseURL: false
        ) else {
            throw URLError(.badURL)
        }
        
        components.queryItems = [
            URLQueryItem(name: "room_id", value: roomId)
        ]
        let (data, _ ) = try await session.data(from: components.url!)
        return try decoder.decode([Message].self, from: data)
    }
    
    func sendMessage(roomId: String, senderId: String, text: String) async throws -> Message {
        var components = URLComponents(
            url: endpoints.chatURL,
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "room_id", value: roomId),
            URLQueryItem(name: "sender_id", value: senderId),
            URLQueryItem(name: "text", value: text)
        ]
        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        let (data, _) = try await session.data(for: request)
        return try decoder.decode(Message.self, from: data)
    }
}

#if DEBUG
struct MockChatService: ChatServiceProtocol {
    var fetchResult: Result<[Message], Error> = .success(.sampleList)
    var sendResult: Result<Message, Error> = .success(.sampleBlue)
    var delay: Duration = .milliseconds(300)

    func fetchMessages(roomId: String) async throws -> [Message] {
        try await Task.sleep(for: delay)
        return try fetchResult.get()
    }

    func sendMessage(roomId: String, senderId: String, text: String) async throws -> Message {
        try await Task.sleep(for: delay)
        return try sendResult.get()
    }
}
#endif


//#Playground {
//    let endpoints = Endpoints.live
//    
//    var comp1 = URLComponents(
//        url: URL(string: "/chat/messages")!,
//        resolvingAgainstBaseURL: false
//    )!
//    var comp2 = URLComponents(
//        url: URL(string: "/chat/messages")!,
//        resolvingAgainstBaseURL: true
//    )!
//
//}
