import SwiftUI

struct AdvancedSettingsView: View {
    @Binding var settings: VoiceDetectionSettings
    let onChange: () -> Void

    var body: some View {
        DisclosureGroup {
            VStack(spacing: 14) {
                LevelPicker(
                    title: "停顿时长",
                    selection: $settings.silenceDurationLevel,
                    options: SilenceDurationLevel.allCases,
                    titleProvider: \.title
                )

                LevelPicker(
                    title: "识别灵敏度",
                    selection: $settings.sensitivityLevel,
                    options: SensitivityLevel.allCases,
                    titleProvider: \.title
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

private struct LevelPicker<Option: Identifiable & Hashable>: View {
    let title: String
    @Binding var selection: Option
    let options: [Option]
    let titleProvider: (Option) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.medium))

            Picker(title, selection: $selection) {
                ForEach(options) { option in
                    Text(titleProvider(option))
                        .tag(option)
                }
            }
            .pickerStyle(.segmented)
        }
    }
}
