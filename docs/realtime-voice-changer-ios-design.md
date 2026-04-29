# iOS/iPad 实时录音变声播放 App 设计方案

日期：2026-04-28

## 0. 已确认的首版决策

- 首版实现“说完一句后自动变声播放”，不做边说边听的实时耳返。
- 播放期间的麦克风输入可以暂时忽略，用于规避外放回录。
- 使用场景以外放为主。
- 首版不保存录音历史。
- App 中文名为“哇声”，英文名为“Wavox”。
- 首版 UI 仅支持中文。

## 1. 需求理解

目标是开发一个在 iPhone/iPad 上使用的实时录音变声播放 App：

- 用户点击“开始”后，App 持续监听麦克风输入。
- 当检测到用户开始说话时，开始收集语音片段。
- 当检测到一段合理的停顿后，认为本句话结束。
- 对这段语音应用变声效果，然后自动播放出来。
- 用户可以选择不同音色预设，例如松鼠、鸭子、小孩、怪兽等。
- App 需要适配 iOS 和 iPadOS，优先本地处理，降低延迟并避免隐私风险。

这里的“识别到语音”建议定义为语音活动检测，也就是判断当前输入是不是人在说话，而不是语音转文字。当前需求并不需要识别文字内容，因此不引入 Speech Framework 或云端 ASR。

## 2. 产品形态

### 2.1 核心使用流程

1. 用户打开 App，授予麦克风权限。
2. 用户选择一个音色预设。
3. 点击开始。
4. App 进入监听状态。
5. 用户说话时，界面显示正在收音。
6. 用户停顿达到阈值后，App 停止当前片段录制。
7. App 对该片段做变声处理并播放。
8. 播放结束后，继续回到监听状态。
9. 用户点击停止，释放麦克风和播放资源。

### 2.2 建议的首版界面

首版界面保持简单：

- 顶部：当前状态，例如“未开始”“正在监听”“正在收音”“正在变声”“正在播放”。
- 中部：音量波形或电平条，用于反馈麦克风输入。
- 音色区域：网格或分段选择器，展示松鼠、鸭子、小孩、怪兽等预设。
- 参数区域：高级设置可折叠，包含停顿时长、灵敏度、音高、播放速度、混响/失真强度。
- 底部：开始/停止主按钮。

iPad 上可使用双栏布局：左侧为音色和参数，右侧为大波形、状态和控制按钮。iPhone 上使用单列布局。

## 3. 技术方案总览

建议使用 Swift + SwiftUI + AVFoundation：

- SwiftUI：构建 iOS/iPadOS 自适应界面。
- AVAudioSession：管理录音和播放音频会话。
- AVAudioEngine：采集麦克风 PCM buffer。
- 本地 VAD：基于音量/RMS/短时能量判断是否有人说话。
- AVAudioUnitTimePitch：调整音高和速度。
- AVAudioUnitDistortion / AVAudioUnitReverb / AVAudioUnitEQ：组合生成不同音色。
- AVAudioPlayerNode：播放处理后的语音片段。

首版不建议引入第三方 DSP 引擎。AVFoundation 的内置 Audio Unit 足够覆盖松鼠、鸭子、小孩、怪兽这类趣味音色，工程复杂度更低，也更容易通过 App Store 审核。

## 4. 音频处理链路

### 4.1 推荐模式：分句实时变声播放

为了避免麦克风和扬声器同时工作造成啸叫、回声和重复录入，首版建议采用“边听边切句，句尾变声播放”的模式：

```text
麦克风输入
  -> PCM Buffer
  -> 音量/能量分析
  -> 语音活动检测
  -> 片段缓存
  -> 检测到停顿
  -> 应用变声效果
  -> 播放变声片段
  -> 回到监听
```

这种模式的体验是：用户说完一句，停顿约 0.7 秒到 1.0 秒后，App 播放变声结果。它不是毫秒级耳返，但更稳定、可控，也更适合外放场景。

### 4.2 可选增强：近实时监听模式

后续可以增加“耳机模式”：

```text
麦克风输入 -> 实时 Audio Unit 效果链 -> 耳机输出
```

该模式需要用户佩戴耳机，并对延迟、回声、蓝牙设备延迟做更多处理。建议作为第二阶段功能，不放入首版核心路径。

## 5. 语音活动检测和停顿策略

### 5.1 检测指标

首版可以使用轻量本地算法：

- RMS 音量：判断当前 buffer 是否超过环境噪声阈值。
- 峰值音量：辅助识别爆破音和短促说话。
- 噪声底估计：开始监听后的前 0.5 到 1 秒采集环境噪声，动态设定阈值。
- 最短语音时长：过滤咳嗽、碰撞、短噪声。
- 最长片段时长：避免用户一直说话导致内存增长。

### 5.2 推荐默认参数

| 参数 | 默认值 | 说明 |
| --- | ---: | --- |
| 前置缓存 | 250 ms | 检测到说话前保留一点声音，避免吞掉开头 |
| 触发确认 | 180 ms | 连续超过阈值才判定开始说话 |
| 结束停顿 | 800 ms | 连续低于阈值后判定一句结束 |
| 最短片段 | 350 ms | 低于该时长不播放 |
| 最大片段 | 10 s | 超过后强制切句 |
| 噪声阈值余量 | +8 到 +12 dB | 相对环境噪声提高阈值 |

### 5.3 状态机

```text
Idle
  -> Listening
  -> SpeechCandidate
  -> RecordingSpeech
  -> Processing
  -> Playing
  -> Listening
```

状态说明：

- Idle：未开始。
- Listening：正在监听环境输入。
- SpeechCandidate：检测到疑似语音，等待触发确认。
- RecordingSpeech：确认正在说话，缓存语音片段。
- Processing：将片段送入变声处理链。
- Playing：播放处理后的语音。

播放时建议暂停或降低监听敏感度，避免把扬声器输出重新录进去。若使用耳机或 VoiceProcessingIO，可以放宽这个限制。

## 6. 音色预设设计

首版音色通过多个 AVAudioUnit 组合实现。参数需要在真机上微调，下面是初始建议：

| 音色 | 音高 | 速度 | 其他效果 | 目标听感 |
| --- | ---: | ---: | --- | --- |
| 松鼠 | +900 到 +1200 cents | 1.08x | 轻微压缩/高频增强 | 尖细、快速、活泼 |
| 鸭子 | +300 到 +500 cents | 0.95x | EQ 强化中频，轻微失真 | 鼻音、滑稽 |
| 小孩 | +500 到 +800 cents | 1.00x | 轻微高频增强 | 年龄更小、清亮 |
| 怪兽 | -700 到 -1100 cents | 0.85x | 低频增强、失真、混响 | 低沉、厚重、夸张 |
| 机器人 | 0 到 -200 cents | 1.00x | 环形调制或强 EQ | 机械感 |
| 原声 | 0 | 1.00x | 无 | 用于对比和调试 |

如果后续希望更像专业变声器，可以增加：

- Formant shifting：改变共振峰，比单纯变调更自然。
- Vocoder / Ring Modulator：机器人、外星人效果更明显。
- Granular pitch shifting：更低延迟但实现复杂度更高。

首版可以先用 AVAudioUnitTimePitch 做核心变调，再用 EQ、失真、混响塑形。

## 7. 关键模块划分

建议项目结构：

```text
Wavox/
  App/
    WavoxApp.swift
  Views/
    MainVoiceChangerView.swift
    VoicePresetGrid.swift
    AudioLevelMeterView.swift
    AdvancedSettingsView.swift
  Audio/
    VoiceChangerEngine.swift
    AudioSessionManager.swift
    VoiceActivityDetector.swift
    SpeechSegmentBuffer.swift
    VoiceEffectProcessor.swift
    VoicePreset.swift
  Models/
    VoiceChangerState.swift
    VoiceDetectionSettings.swift
  Resources/
    Localizable.xcstrings
```

### 7.1 VoiceChangerEngine

负责统一编排录音、检测、处理、播放：

- 配置 AVAudioSession。
- 启动/停止 AVAudioEngine。
- 从 input node 接收 PCM buffer。
- 将 buffer 送入 VoiceActivityDetector。
- 管理当前状态机。
- 在一句话结束后调用 VoiceEffectProcessor。
- 调度 AVAudioPlayerNode 播放结果。

### 7.2 VoiceActivityDetector

负责判断语音开始和结束：

- 输入短时 PCM buffer。
- 输出 `speechStarted`、`speechContinued`、`speechEnded` 等事件。
- 支持灵敏度和停顿时长配置。
- 支持噪声底动态校准。

### 7.3 SpeechSegmentBuffer

负责缓存语音片段：

- 保留前置缓存。
- 追加当前语音 buffer。
- 控制最大片段长度。
- 输出完整 AVAudioPCMBuffer 或临时音频文件。

首版建议片段较短时使用内存 buffer；若支持很长片段，再落盘到临时 CAF/WAV 文件。

### 7.4 VoiceEffectProcessor

负责将原始语音转换为目标音色：

- 根据 VoicePreset 构建效果链。
- 对片段做离线渲染，生成处理后的 PCM buffer。
- 返回给播放器。

离线渲染比边录边改更容易控制质量和稳定性，适合“说完一句自动播放”的首版体验。

## 8. 权限和系统能力

需要配置：

- `NSMicrophoneUsageDescription`：说明需要麦克风用于实时变声。
- `AVAudioSession.Category.playAndRecord`：同时支持录音和播放。
- `AVAudioSession.Mode.voiceChat` 或 `measurement`：
  - `voiceChat` 更有利于回声消除和外放场景。
  - `measurement` 更适合干净采集，但不处理回声。
- `defaultToSpeaker`：允许外放播放变声结果。
- `allowBluetooth` / `allowBluetoothA2DP`：支持蓝牙设备，但要注意蓝牙延迟。

首版建议默认：

```text
category: playAndRecord
mode: voiceChat
options: defaultToSpeaker, allowBluetooth
```

如果用户开启“高质量采样/耳机模式”，再切换到更适合处理的配置。

## 9. 延迟和体验目标

建议首版体验指标：

- 说话开始检测延迟：低于 250 ms。
- 句尾停顿判定：默认 800 ms，可调 500 到 1500 ms。
- 变声处理时间：1 到 3 秒语音应低于 200 ms。
- 播放启动延迟：处理完成后低于 100 ms。

用户感知上，首版会是“说完一句立刻用趣味声音复读”，而不是“边说边实时耳返”。这更符合 iPhone/iPad 外放使用场景。

## 10. 数据和隐私

首版不需要账号、不需要云端、不需要保存历史录音。

默认策略：

- 音频只在本机内存或临时文件中处理。
- 播放结束后释放片段 buffer。
- 不上传原始音频。
- 不保存用户录音，除非后续明确增加“保存作品”功能。

如后续支持保存或分享，需要增加：

- 本地录音库。
- 文件导出。
- 删除和清理机制。
- 明确的隐私说明。

## 11. 里程碑计划

### Phase 1：工程搭建和基础录放

- 创建 iOS/iPadOS SwiftUI 工程。
- 配置麦克风权限和 AVAudioSession。
- 实现开始/停止录音。
- 实现输入音量电平显示。
- 实现录一段后原声播放。

验收标准：

- 真机上可以授权麦克风。
- 点击开始后能看到音量反馈。
- 停止后资源能正常释放。

### Phase 2：VAD 分句和自动播放

- 实现 VoiceActivityDetector。
- 支持前置缓存、触发确认、结束停顿。
- 检测一句话结束后自动播放原声片段。
- 增加状态显示。

验收标准：

- 用户说一句话后，停顿约 800 ms 自动播放。
- 短噪声不会频繁触发。
- 连续说多句话能逐句处理。

### Phase 3：变声预设

- 实现 VoicePreset 模型。
- 实现松鼠、鸭子、小孩、怪兽、原声预设。
- 接入 AVAudioUnitTimePitch、EQ、Distortion、Reverb。
- UI 支持切换音色。

验收标准：

- 每个预设听感有明显区别。
- 切换预设后下一句话使用新音色。
- 处理耗时不明显影响体验。

### Phase 4：参数调节和 iPad 适配

- 增加停顿时长、灵敏度、音高、速度等高级设置。
- 适配 iPhone/iPad 横竖屏。
- 优化大屏布局和状态反馈。

验收标准：

- iPhone 和 iPad 上布局清晰。
- 用户能调整停顿长短和灵敏度。
- 设备旋转后布局稳定。

### Phase 5：真机调优和异常处理

- 处理麦克风权限拒绝。
- 处理音频中断，例如电话、Siri、耳机切换。
- 调优外放回录问题。
- 测试蓝牙耳机、内置麦克风、iPad 外放。

验收标准：

- 权限拒绝时有明确引导。
- 音频中断恢复后 App 状态正确。
- 外放环境下不会明显重复录入播放声音。

## 12. 测试计划

### 12.1 单元测试

- VoiceActivityDetector 阈值判断。
- 停顿计时和状态转换。
- VoicePreset 参数映射。
- SpeechSegmentBuffer 前置缓存和最大长度限制。

### 12.2 真机测试

必须用真机测试，模拟器无法完整验证麦克风、扬声器、蓝牙和音频会话行为。

测试设备建议：

- iPhone 一台。
- iPad 一台。
- 有线或 USB-C 耳机。
- 蓝牙耳机。

### 12.3 场景测试

- 安静环境说话。
- 有背景噪声环境说话。
- 很短词语，例如“你好”。
- 连续长句。
- 用户说话时切换音色。
- 播放中点击停止。
- App 退后台再回来。
- 电话或系统音频中断。

## 13. 风险和取舍

### 13.1 外放回录

iPhone/iPad 同时录音和外放时，麦克风可能录到扬声器播放的变声音频，造成重复触发。首版通过“播放时暂停监听或降低监听敏感度”规避。

### 13.2 真正实时耳返延迟

如果要做到用户边说边听到变声，需要更复杂的实时 DSP 链路，并且最好要求佩戴耳机。首版采用分句播放，体验更稳定。

### 13.3 音色自然度

AVAudioUnitTimePitch 主要改变音高和速度，趣味效果足够，但不一定像专业变声器那样自然。后续可引入 formant shifting 或专业 DSP。

### 13.4 VAD 准确性

简单能量检测在噪声环境中可能误触发。首版通过动态噪声底、最短片段、触发确认降低误判。若后续要求更高，可接入 WebRTC VAD 或 Apple SoundAnalysis。

## 14. 建议的首版范围

建议首版只做以下功能：

- iPhone/iPad SwiftUI App。
- 开始/停止监听。
- 麦克风权限处理。
- 音量电平显示。
- 本地语音活动检测。
- 句尾停顿后自动变声播放。
- 松鼠、鸭子、小孩、怪兽、原声五个预设。
- 停顿时长和灵敏度可调。

暂不做：

- 语音转文字。
- 云端变声。
- 录音历史保存。
- 社交分享。
- 多轨编辑。
- 专业实时耳返。

## 15. 待确认问题

进入实现前建议确认：

1. 首版是否接受“说完一句后自动变声播放”，而不是“边说边立刻耳返”？
2. 是否需要支持外放为主，还是默认假设用户戴耳机？
3. 是否需要保存每次变声结果到本地历史？
4. App 名称是否暂定为 Wavox？
5. UI 语言首版使用中文、英文，还是双语？
