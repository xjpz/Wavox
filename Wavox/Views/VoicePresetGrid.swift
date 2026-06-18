import SwiftUI

struct VoicePresetGrid: View {
    @Binding var selectedPreset: VoicePreset
    let isDisabled: Bool

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("音色")
                .font(.headline)

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(VoicePreset.allCases) { preset in
                    Button {
                        selectedPreset = preset
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: preset.symbolName)
                                .font(.system(size: 20, weight: .semibold))
                                .frame(height: 22)

                            Text(preset.name)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 64)
                    }
                    .buttonStyle(PresetButtonStyle(isSelected: selectedPreset == preset))
                    .disabled(isDisabled)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct PresetButtonStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isSelected ? .white : .primary)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.blue : Color(.tertiarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.blue : Color(.separator), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(.snappy(duration: 0.16), value: isSelected)
    }
}
