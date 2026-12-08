import SwiftUI

/// Lets the user pick a single paragraph/block of a Lithium answer and refine only that section
/// (shorter, more formal, better closing, or a custom edit) without regenerating the entire message.
struct InlineEditSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let chatID: UUID
    let message: Message

    @State private var blocks: [String] = []
    @State private var selectedIndex: Int = 0
    @State private var customInstruction = ""
    @State private var busy = false
    @State private var error: String? = nil

    private let presets: [(title: String, icon: String, prompt: String)] = [
        ("Acortar", "scissors", "Acorta este bloque a la mitad manteniendo la idea principal y el tono."),
        ("Más formal", "briefcase", "Reescribe este bloque en un tono más profesional y formal."),
        ("Más cercano", "hand.wave", "Reescribe este bloque en un tono cercano y natural en español."),
        ("Mejorar cierre", "sparkles", "Mejora este bloque con un cierre más claro y persuasivo."),
        ("Agregar ejemplo", "list.bullet.rectangle", "Enriquece este bloque agregando un ejemplo concreto y breve.")
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Toca el bloque que quieres ajustar:")
                            .font(.k(.footnote))
                            .foregroundStyle(Palette.ink3)
                            .padding(.horizontal, 4)

                        ForEach(Array(blocks.enumerated()), id: \.offset) { index, block in
                            let selected = index == selectedIndex
                            Button {
                                selectedIndex = index
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text("Bloque \(index + 1)")
                                            .font(.k(.caption).weight(.semibold))
                                            .foregroundStyle(selected ? Palette.accent : Palette.ink3)
                                        Spacer()
                                        if selected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(Palette.accent)
                                        }
                                    }
                                    Text(block)
                                        .font(.k(.body))
                                        .foregroundStyle(Palette.ink)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding(14)
                                .background(selected ? Palette.raised : Palette.sunk,
                                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(selected ? Palette.accent : Color.clear, lineWidth: 1.5)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                }

                Divider()

                VStack(spacing: 10) {
                    if let error {
                        Text(error)
                            .font(.k(.caption))
                            .foregroundStyle(Palette.redText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(presets, id: \.title) { preset in
                                Button {
                                    apply(preset.prompt)
                                } label: {
                                    Label(preset.title, systemImage: preset.icon)
                                        .font(.k(.footnote).weight(.semibold))
                                        .foregroundStyle(Palette.ink)
                                        .padding(.horizontal, 12)
                                        .frame(height: 34)
                                        .background(Palette.raised, in: Capsule())
                                        .overlay(Capsule().stroke(Palette.line, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                                .disabled(busy || blocks.isEmpty)
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        TextField("O pide un cambio puntual…", text: $customInstruction)
                            .font(.k(.body))
                            .padding(.horizontal, 14)
                            .frame(height: 42)
                            .background(Palette.sunk, in: Capsule())
                            .submitLabel(.send)
                            .onSubmit {
                                let clean = customInstruction.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !clean.isEmpty { apply(clean) }
                            }

                        Button {
                            let clean = customInstruction.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !clean.isEmpty { apply(clean) }
                        } label: {
                            if busy {
                                ProgressView()
                                    .frame(width: 40, height: 40)
                            } else {
                                FlameCircle(systemImage: "wand.and.stars",
                                            enabled: !customInstruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !blocks.isEmpty)
                            }
                        }
                        .buttonStyle(PressScale())
                        .disabled(busy || customInstruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || blocks.isEmpty)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Palette.bg)
            }
            .background(Palette.bg)
            .navigationTitle("Edición puntual")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                if let versions = store.message(chatID, message.id)?.versions, !versions.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Deshacer") {
                            store.undoLastBotEdit(chatID: chatID, messageID: message.id)
                            reloadBlocks()
                        }
                    }
                }
            }
            .onAppear { reloadBlocks() }
        }
        .presentationDetents([.medium, .large])
    }

    private func reloadBlocks() {
        let text = store.message(chatID, message.id)?.text ?? message.text
        let split = text.components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        blocks = split.isEmpty ? [text] : split
        selectedIndex = min(selectedIndex, max(0, blocks.count - 1))
    }

    private func apply(_ instruction: String) {
        guard blocks.indices.contains(selectedIndex), !busy else { return }
        busy = true
        error = nil
        let targetIndex = selectedIndex
        let currentBlocks = blocks
        Task {
            let failure = await store.refineMessageBlock(
                chatID: chatID,
                messageID: message.id,
                blockIndex: targetIndex,
                blocks: currentBlocks,
                instruction: instruction
            )
            busy = false
            if let failure {
                error = failure
            } else {
                customInstruction = ""
                reloadBlocks()
            }
        }
    }
}
