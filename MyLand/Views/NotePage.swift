import SwiftUI

struct NotePage: View {
    @Bindable var note: NoteService

    var body: some View {
        TextEditor(text: $note.text)
            .font(.system(size: 13))
            .scrollContentBackground(.hidden)
            .scrollIndicators(.never)
            .tint(.yellow)
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .overlay(alignment: .topLeading) {
                if note.text.isEmpty {
                    Text("Click and write a quick note. It saves by itself.")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 10)
                        .allowsHitTesting(false)
                }
            }
            .accessibilityLabel("Quick note")
    }
}
