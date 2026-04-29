import SwiftUI

struct VoicePresetGrid: View {
    @Binding var selectedPreset: VoicePreset
    let isDisabled: Bool

    private let columns = [
        GridItem(.adaptive(minimum: 112), spacing: 12)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("音色")
                .font(.headline)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(VoicePreset.allCases) { preset in
                    Button {
                        selectedPreset = preset
                    } label: {
                        VStack(spacing: 10) {
                            Image(systemName: preset.symbolName)
                                .font(.title2)
                                .frame(height: 28)

                            Text(preset.name)
                                .font(.body.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 94)
                    }
                    .buttonStyle(PresetButtonStyle(isSelected: selectedPreset == preset))
                    .disabled(isDisabled)
                }
            }
        }
        .padding(18)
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
