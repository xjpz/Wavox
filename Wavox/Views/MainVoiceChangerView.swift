import SwiftUI

struct MainVoiceChangerView: View {
    @EnvironmentObject private var engine: VoiceChangerEngine

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 24) {
                        StatusPanel(
                            state: engine.state,
                            level: engine.audioLevel,
                            action: {
                                if engine.state.isRunning {
                                    engine.stop()
                                } else {
                                    engine.start()
                                }
                            }
                        )

                        VoicePresetGrid(
                            selectedPreset: $engine.selectedPreset,
                            isDisabled: engine.state == .playing || engine.state == .processing
                        )

                        AdvancedSettingsView(settings: $engine.settings) {
                            engine.applySettingsChange()
                        }
                    }
                    .padding(.horizontal, proxy.size.width > 700 ? 56 : 20)
                    .padding(.vertical, 24)
                    .frame(maxWidth: 860)
                    .frame(maxWidth: .infinity)
                }
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle("哇声")
        }
    }
}

private struct StatusPanel: View {
    let state: VoiceChangerState
    let level: Double
    let action: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 6) {
                Text(state.title)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                Text(state.detail)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 42)
            }

            AudioLevelMeterView(level: level, isActive: state.isRunning)
                .frame(height: 92)

            StartStopButton(
                isRunning: state.isRunning,
                action: action
            )
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct StartStopButton: View {
    let isRunning: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(isRunning ? "停止" : "开始", systemImage: isRunning ? "stop.fill" : "record.circle")
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 56)
        }
        .buttonStyle(.borderedProminent)
        .tint(isRunning ? .red : .blue)
        .controlSize(.large)
    }
}

#Preview {
    MainVoiceChangerView()
        .environmentObject(VoiceChangerEngine())
}
