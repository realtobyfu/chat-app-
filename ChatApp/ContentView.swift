//
//  ContentView.swift
//  ChatApp
//
//  Created by Tobias Fu on 5/7/26.
//

import SwiftUI

// the parents always take a hold of the dependencies of the child
// (a way to create the children / we can also use a VM Factory)
struct ContentView: View {
    @Environment(\.chatService) var chatService
    var body: some View {
        NavigationStack {
            List {
                NavigationLink("tobias") {
                    ChatView(chatViewModel: ChatViewModel(roomId: "tobias", service: chatService as! ChatService))
                }
            }
        }
    }
}
