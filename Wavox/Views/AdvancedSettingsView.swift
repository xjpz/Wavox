import SwiftUI

struct AdvancedSettingsView: View {
    @Binding var settings: VoiceDetectionSettings
    let onChange: () -> Void

    var body: some View {
        DisclosureGroup {
            VStack(spacing: 18) {
                SettingSlider(
                    title: "停顿时长",
                    value: $settings.silenceDuration,
                    range: 0.5...1.5,
                    step: 0.1,
                    suffix: "秒"
                )

                SettingSlider(
                    title: "识别灵敏度",
                    value: $settings.sensitivity,
                    range: 0.2...0.9,
                    step: 0.05,
                    suffix: ""
                )
            }
            .padding(.top, 14)
        } label: {
            Text("高级设置")
                .font(.headline)
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8))
        .onChange(of: settings) {
            onChange()
        }
    }
}

private struct SettingSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let suffix: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text(displayValue)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Slider(value: $value, in: range, step: step)
        }
    }

    private var displayValue: String {
        if suffix.isEmpty {
            return String(format: "%.2f", value)
        }
        return String(format: "%.1f%@", value, suffix)
    }
}
