//
//  DeckCardViewerView.swift
//  ReviewFeature
//

package import SwiftUI
import AmgiCardWeb
import AppCore
import Theme
import ReviewCore
import Sharing

/// View-only revision of a deck: flip through every card, nothing is graded
/// and nothing is rescheduled.
package struct DeckCardViewerView: View {
    let title: String
    let onDismiss: () -> Void

    @Shared(.appStorage(ReviewPreferences.Keys.openLinksExternally))
    private var openLinksExternally: Bool = true

    @Shared(.appStorage(ReviewPreferences.Keys.cardContentAlignment))
    private var cardContentAlignment: String = CardWebViewContentAlignment.center.rawValue

    @Environment(\.palette) private var palette
    @State private var viewer: DeckCardViewer

    package init(deckName: String, title: String, onDismiss: @escaping () -> Void) {
        self.title = title
        self.onDismiss = onDismiss
        _viewer = State(initialValue: DeckCardViewer(deckName: deckName))
    }

    package var body: some View {
        NavigationStack {
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done", action: onDismiss)
                    }
                }
        }
        .task { viewer.start() }
    }

    @ViewBuilder
    private var content: some View {
        if viewer.isLoading {
            ProgressView("Loading cards\u{2026}")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let message = viewer.errorMessage {
            Text(message)
                .foregroundStyle(palette.textSecondary)
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewer.cardIds.isEmpty {
            Text("This deck has no cards.")
                .foregroundStyle(palette.textSecondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 0) {
                CardWebView(
                    html: viewer.showAnswer ? viewer.backHTML : viewer.frontHTML,
                    cardCSS: viewer.cardCSS,
                    autoplayEnabled: false,
                    isAnswerSide: viewer.showAnswer,
                    openLinksExternally: openLinksExternally,
                    contentAlignment: CardWebViewContentAlignment(rawValue: cardContentAlignment) ?? .center,
                    onShowAnswerRequested: { viewer.showAnswer = true }
                )
                .id(viewer.index)
                controls
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 12) {
            Button {
                viewer.flip()
            } label: {
                Text(viewer.showAnswer ? "Show Question" : "Show Answer")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)

            HStack {
                Button {
                    viewer.previous()
                } label: {
                    Label("Previous", systemImage: "chevron.left")
                }
                .disabled(!viewer.hasPrevious)

                Spacer()

                Text("\(viewer.position) / \(viewer.total)")
                    .monospacedDigit()
                    .foregroundStyle(palette.textSecondary)

                Spacer()

                Button {
                    viewer.next()
                } label: {
                    HStack(spacing: 4) {
                        Text("Next")
                        Image(systemName: "chevron.right")
                    }
                }
                .disabled(!viewer.hasNext)
            }
        }
        .padding()
    }
}
