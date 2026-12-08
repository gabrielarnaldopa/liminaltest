import SwiftUI

// MARK: - The pieces of every settings page (the same design as the settings home)

/// A settings page: white cards on the background, the title small in the bar.
struct SettingsPage<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.bg)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A card of rows, with a small title above and a note below.
struct SettingsGroup<Content: View>: View {
    var header: String? = nil
    var footer: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let header {
                Text(header)
                    .font(.k(.subheadline).weight(.medium))
                    .foregroundStyle(Palette.ink3)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 8)
                    .accessibilityAddTraits(.isHeader)
            }
            SheetCard { content }
            if let footer {
                Text(footer)
                    .font(.k(.footnote))
                    .foregroundStyle(Palette.ink3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
            }
        }
        .padding(.top, header == nil ? 18 : 24)
    }
}

/// Icon, title and an optional line under it: the left side of most rows.
struct RowLabel: View {
    var icon: String? = nil
    let title: String
    var detail: String? = nil
    var tint: Color = Palette.ink

    var body: some View {
        HStack(spacing: 14) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(tint == Palette.ink ? Palette.ink2 : tint)
                    .frame(width: 26)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.k(.body))
                    .foregroundStyle(tint)
                    .fixedSize(horizontal: false, vertical: true)
                if let detail, !detail.isEmpty {
                    Text(detail)
                        .font(.k(.subheadline))
                        .foregroundStyle(Palette.ink3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// A row with a switch.
struct ToggleRow: View {
    var icon: String? = nil
    let title: String
    var detail: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            RowLabel(icon: icon, title: title, detail: detail)
        }
        .tint(Palette.green)
        .padding(.horizontal, 18)
        .padding(.vertical, detail == nil ? 11 : 12)
    }
}

/// A choice that shows its value; tapping it opens the list.
struct ChoiceRow<T: Hashable>: View {
    var icon: String? = nil
    let title: String
    let options: [T]
    let name: (T) -> String
    @Binding var selection: T

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.self) { option in
                    Text(name(option)).tag(option)
                }
            }
        } label: {
            HStack(spacing: 10) {
                RowLabel(icon: icon, title: title)
                Spacer(minLength: 8)
                Text(name(selection))
                    .font(.k(.body))
                    .foregroundStyle(Palette.ink3)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.ink3)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 15)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A row that does something: «Abrir el navegador», «Cerrar sesión».
struct ActionRow: View {
    var icon: String? = nil
    let title: String
    var detail: String? = nil
    var destructive = false
    var chevron = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                RowLabel(icon: icon, title: title, detail: detail, tint: destructive ? Palette.redText : Palette.ink)
                Spacer(minLength: 8)
                if chevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.ink3)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, detail == nil ? 15 : 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A row that opens another page, with its current value on the right.
struct NavValueRow<Destination: View>: View {
    var icon: String? = nil
    let title: String
    var value: String? = nil
    @ViewBuilder var destination: () -> Destination

    var body: some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 10) {
                RowLabel(icon: icon, title: title)
                Spacer(minLength: 8)
                if let value {
                    Text(value)
                        .font(.k(.body))
                        .foregroundStyle(Palette.ink3)
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.ink3)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 15)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A row that only shows something: a title and its value.
struct ValueRow: View {
    var icon: String? = nil
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 10) {
            RowLabel(icon: icon, title: title)
            Spacer(minLength: 8)
            Text(value)
                .font(.k(.body))
                .foregroundStyle(Palette.ink3)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
        .accessibilityElement(children: .combine)
    }
}

/// A text box inside a card.
struct FieldRow<Field: View>: View {
    @ViewBuilder var field: Field

    var body: some View {
        field
            .font(.k(.body))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
    }
}

/// A paragraph inside a card, with an optional icon.
struct NoteRow: View {
    var icon: String? = nil
    var iconTint: Color = Palette.ink3
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            if let icon {
                Image(systemName: icon)
                    .foregroundStyle(iconTint)
                    .frame(width: 26)
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(.k(.subheadline))
                .foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }
}

/// Two to four choices side by side; the chosen one stands out (theme, tone, model, effort…).
struct PillSegments<T: Hashable>: View {
    let options: [T]
    let name: (T) -> String
    @Binding var selection: T
    var label = ""

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { option in
                let on = option == selection
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { selection = option }
                } label: {
                    Text(name(option))
                        .font(.k(.subheadline).weight(on ? .semibold : .regular))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background {
                            if on {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Palette.raised)
                                    .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(label.isEmpty ? name(option) : "\(label): \(name(option))")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Palette.sunk, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(8)
    }
}

/// A small rounded button inside a row: «Conectar», «Probar».
struct RowButton: View {
    let title: String
    var prominent = false
    var busy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if busy { ProgressView().controlSize(.small) }
                Text(title)
                    .font(.k(.footnote).weight(.semibold))
            }
            .foregroundStyle(prominent ? Palette.bg : Palette.ink)
            .padding(.horizontal, 14)
            .frame(height: 34)
            .background(prominent ? Palette.ink : Palette.sunk, in: Capsule())
        }
        .buttonStyle(PressScale())
        .disabled(busy)
    }
}

/// The square with a service's symbol, at the left of a connector row.
struct ServiceIcon: View {
    let symbol: String
    var tint: Color = Palette.ink2

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .regular))
            .foregroundStyle(tint)
            .frame(width: 38, height: 38)
            .background(Palette.sunk, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .accessibilityHidden(true)
    }
}
