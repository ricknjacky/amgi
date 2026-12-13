//
//  DeckCardViewer.swift
//  ReviewCore
//

import AnkiClients
public import AnkiKit
import AnkiServices
import Dependencies
import Foundation
public import Observation

/// A view-only walk through every card in a deck, for revising. It never
/// touches the scheduler: no answer is recorded, no due date moves.
@Observable @MainActor
public final class DeckCardViewer {
    public let deckName: String

    public private(set) var cardIds: [CardID] = []
    public private(set) var index = 0
    public private(set) var frontHTML = ""
    public private(set) var backHTML = ""
    public private(set) var cardCSS = ""
    public private(set) var isLoading = true
    public private(set) var errorMessage: String?
    public var showAnswer = false

    @ObservationIgnored @Dependency(\.cardClient) private var cardClient
    @ObservationIgnored @Dependency(\.cardRenderingService) private var cardRendering
    @ObservationIgnored private var renderTask: Task<Void, Never>?

    public var total: Int { cardIds.count }
    public var position: Int { index + 1 }
    public var hasPrevious: Bool { index > 0 }
    public var hasNext: Bool { index + 1 < cardIds.count }
    public var currentCardId: CardID? { cardIds.indices.contains(index) ? cardIds[index] : nil }

    public init(deckName: String) {
        self.deckName = deckName
    }

    public func start() {
        guard cardIds.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        let search = DeckSearch.term(deckName)
        let cardClient = self.cardClient
        Task {
            do {
                cardIds = try await cardClient.searchIds(search)
                isLoading = false
                render()
            } catch {
                isLoading = false
                errorMessage = error.localizedDescription
            }
        }
    }

    public func next() {
        guard hasNext else { return }
        index += 1
        showAnswer = false
        render()
    }

    public func previous() {
        guard hasPrevious else { return }
        index -= 1
        showAnswer = false
        render()
    }

    public func flip() {
        showAnswer.toggle()
    }

    private func render() {
        renderTask?.cancel()
        guard let cardId = currentCardId else { return }
        let cardRendering = self.cardRendering
        renderTask = Task {
            let rendered: (front: String, back: String, css: String)? = await Task.detached {
                guard let result = try? cardRendering.renderCard(cardId) else { return nil }
                return (result.frontHTML, result.backHTML, result.cardCSS)
            }.value
            guard !Task.isCancelled else { return }
            if let rendered {
                frontHTML = strippingTypedAnswerPlaceholders(from: rendered.front)
                backHTML = strippingTypedAnswerPlaceholders(from: rendered.back)
                cardCSS = rendered.css
                errorMessage = nil
            } else {
                frontHTML = "<p>Couldn't render this card.</p>"
                backHTML = frontHTML
                cardCSS = ""
            }
        }
    }
}
