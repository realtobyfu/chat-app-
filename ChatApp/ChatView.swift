//
//  ContentView.swift
//  ChatApp
//
//  Created by Tobias Fu on 5/7/26.
//

import SwiftUI

// Service: if not using Existential type, we can not swap it out for testing
// VM: represent all the business logics here

// we cannot create all the dependencies here

// TODO: model the possible states of the view
@MainActor @Observable
final class ChatViewModel: Identifiable {
    enum LoadState { case idle, loading, loaded, failed(Error) }
    enum SendState { case idle, sending, failed(Error) }
    var messages: [Message] = []
    
    var loadState: LoadState = .idle
    var sendState: SendState = .idle
    var draft: String = ""
    // (note on states): this could be a better fit because fetching and sending have
    // different lifecycles, and a send failure shouldn't blank the conversation.
    // The view reads 'sendState' to disable the button / show an inline error
    private let service: any ChatServiceProtocol
    
    let roomId: String
    let senderId: String = "blue"

    // (note on task): we want to store the task so it can be cancelled latter
    private var sendTask: Task<Void, Never>?
    var id: String { roomId }
    var isSending: Bool {
        if case .sending = sendState { return true }
        return false
    }
    
    var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }
    // use an enum to represent error / normal states
    
    // TODO: store the Task here so we can memoize its across
    // so we can cancel it and it doesn't spill out into different views
    // different
    // Booleans need to be named as an assertion on the received "is..." 'has...'
    init(roomId: String, service: ChatServiceProtocol) {
        self.roomId = roomId
        self.service = service
    }
    
    func sendMessage() {
        guard canSend else { return }
        let text = draft
        sendTask?.cancel()
        sendTask = Task { [weak self] in
            guard let self else { return }
            self.sendState = .sending
            do {
                let sent = try await self.service.sendMessage(roomId: roomId, senderId: senderId, text: text)
                self.messages.append(sent)
                self.draft = ""
                self.sendState = .idle
            } catch is CancellationError {
                self.sendState = .idle
            } catch {
                self.sendState = .failed(error)
            }
        }
    }
    
    func dismissSendError() {
        sendState = .idle
    }
    
    func retryLoad() {
        Task { await load() }
    }
        
    func onTask() async {
        guard case .idle = loadState else { return }
        await load()
    }
    
    private func load() async {
        loadState = .loading
        do {
            messages = try await service.fetchMessages(roomId: roomId)
            loadState = .loaded
        } catch {
            loadState = .failed(error)
        }
    }
}

// Product experience:
// TODO: think about cases with empty message
// indicate that the message is being sent

struct ChatView: View {
    @State var viewModel: ChatViewModel
    @Environment(\.chatService) var chatService

    init(chatViewModel: ChatViewModel) {
        self.viewModel = chatViewModel
    }
    
    var body: some View {
        VStack(spacing: 0) {
            content
            composer
        }
        .navigationTitle("Chat")
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.onTask() }
    }
    
    @ViewBuilder
    private var content: some View {
        switch viewModel.loadState {
        case .idle, .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(let error):
            ContentUnavailableView {
                Label("Couldn't load messages", systemImage: "exclamationmark.triangle")
            } description: {
                Text(error.localizedDescription)
            } actions: {
                Button("Retry") { viewModel.retryLoad() }
            }
        case .loaded:
            MessagesList(messages: viewModel.messages)
        }
    }
    
    @ViewBuilder
    private var composer: some View {
        VStack(spacing: 8) {
            if case .failed(let error) = viewModel.sendState {
                SendErrorBanner(
                    error: error,
                    onRetry: { viewModel.sendMessage() },
                    onDismiss: { viewModel.dismissSendError() }
                )
            }
            Divider()
            HStack {
                TextField("Message Notion...", text: $viewModel.draft)
                    .textFieldStyle(.roundedBorder)
                    .disabled(viewModel.isSending)
                    .onSubmit { viewModel.sendMessage() }
                Button {
                    viewModel.sendMessage()
                } label: {
                    if viewModel.isSending { ProgressView() } else { Text("Send") }
                }
                .disabled(!viewModel.canSend)
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
    }

}

// MARK: - Subviews (presentational, no VM)
private struct MessagesList: View {
    let messages: [Message]
    
    var body: some View {
        List(messages) { message in
            MessageRow(message: message)
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
    }
}

private struct MessageRow: View {
    let message: Message
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(message.senderName)
                .foregroundStyle(message.senderName == "Red" ? .red : .blue)
                .font(.subheadline)
            Text(message.text)
        }
    }
}

private struct SendErrorBanner: View {
    let error: Error
    let onRetry: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(.red)

            Text("Couldn't send. \(error.localizedDescription)")
                .font(.footnote)
                .lineLimit(2)

            Spacer()

            Button("Retry", action: onRetry)
                .font(.footnote.weight(.semibold))

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.footnote)
            }
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.red.opacity(0.1), in: .rect(cornerRadius: 8))
        .padding(.horizontal)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

enum FakeError: Error {
    case fake
}

#Preview {
    SendErrorBanner(
        error: FakeError.fake,
        onRetry: {
            print(
                "retry called"
            )
        },
        onDismiss: {
            print(
                "dismissed"
            )
        })
}

#Preview("ChatView — load failure") {
    NavigationStack {
        ChatView(chatViewModel: ChatViewModel(
            roomId: "preview",
            service: MockChatService(fetchResult: .failure(URLError(.timedOut)))
        ))
    }
}

#Preview("ChatView — send failure") {
    NavigationStack {
        ChatView(chatViewModel: ChatViewModel(
            roomId: "preview",
            service: MockChatService(sendResult: .failure(URLError(.notConnectedToInternet)))
        ))
    }
}
