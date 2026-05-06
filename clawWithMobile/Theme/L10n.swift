import SwiftUI
import Combine

// MARK: - Language Setting

enum AppLanguage: String, CaseIterable {
    case zh = "zh"
    case en = "en"

    var displayName: String {
        switch self {
        case .zh: return "中文"
        case .en: return "English"
        }
    }
}

final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()
    private static let storageKey = "app_language"

    @Published var current: AppLanguage {
        didSet {
            UserDefaults.standard.set(current.rawValue, forKey: Self.storageKey)
        }
    }

    private init() {
        if let raw = UserDefaults.standard.string(forKey: Self.storageKey),
           let saved = AppLanguage(rawValue: raw) {
            self.current = saved
        } else {
            // First launch — follow the system preferred language
            let pref = Locale.preferredLanguages.first ?? "en"
            self.current = pref.lowercased().hasPrefix("zh") ? .zh : .en
        }
    }
}

// MARK: - Localization Strings

enum L10n {
    private static var lang: AppLanguage { LanguageManager.shared.current }
    private static var isEN: Bool { lang == .en }

    // MARK: Tabs
    static var tabChat: String { isEN ? "Chat" : "对话" }
    static var tabModels: String { isEN ? "Lynto" : "聆拓" }
    static var tabSkills: String { isEN ? "Skills" : "技能" }
    static var tabProfile: String { isEN ? "Personal" : "个性化" }

    // MARK: Chat
    static var intelligence: String { "Intelligence" }
    static var inputPlaceholder: String { isEN ? "Message intelligence..." : "输入消息..." }
    static var compacting: String { isEN ? "Compacting context..." : "正在压缩上下文..." }
    static var clearChat: String { isEN ? "Clear Chat" : "清空当前对话" }
    static var newChat: String { isEN ? "New Chat" : "新建对话" }
    static var noConversations: String { isEN ? "No Conversations" : "暂无对话" }
    static var startNewChat: String { isEN ? "Start New Chat" : "开始新对话" }
    static var loadModelFirst: String { isEN ? "Load a model in Models tab first" : "请先在模型页面加载模型" }
    static var searchConversations: String { isEN ? "Search conversations..." : "搜索对话..." }
    static var delete: String { isEN ? "Delete" : "删除" }
    static var copy: String { isEN ? "Copy" : "复制" }

    // MARK: Message Bubble
    static var thinkingCollapse: String { isEN ? "Hide thinking" : "收起思考过程" }
    static var thinkingExpand: String { isEN ? "Show thinking" : "查看思考过程" }

    // MARK: Models
    static var chooseYour: String { isEN ? "Choose Your" : "选择你的" }
    static var localLLM: String { isEN ? "Large Language Model" : "大语言 文本 模型" }
    static var modelsSubtitle: String { isEN ? "Download and configure LLMs to run entirely on your hardware. Zero data leaks, total privacy." : "下载并配置本地运行的大模型，零数据泄漏，完全私密。" }
    static var modelActive: String { isEN ? "MODEL ACTIVE" : "模型运行中" }
    static var systemReady: String { isEN ? "SYSTEM READY" : "系统就绪" }
    static var active: String { "ACTIVE" }
    static var recommended: String { isEN ? "Rec" : "推荐" }
    static var downloaded: String { isEN ? "Downloaded" : "已下载" }
    static var needDownload: String { isEN ? "Need Download" : "需下载" }
    static var ready: String { "Ready" }
    static var modelRunning: String { isEN ? "Model Running" : "模型运行中" }
    static func downloading(_ pct: Int) -> String { isEN ? "Downloading \(pct)%" : "下载中 \(pct)%" }
    static var loadingToMemory: String { isEN ? "Loading model..." : "加载模型到内存..." }
    static var tapToRetry: String { isEN ? "Tap to Retry" : "点击重试" }
    static var loadModel: String { isEN ? "Load Model" : "加载模型" }
    static var downloadAndLoad: String { isEN ? "Download & Load" : "下载并加载" }

    // MARK: Skills
    static var neuralCapabilities: String { isEN ? "Neural Capabilities" : "神经能力" }
    static var skillsSubtitle: String { isEN ? "Configure how your local intelligence interacts. Enable modular tools or craft proprietary logic chains." : "配置本地智能的交互方式，启用模块化工具或构建专属逻辑链。" }
    static var createCustomSkill: String { isEN ? "Create Custom Skill" : "创建自定义技能" }
    static var builtinModules: String { isEN ? "BUILT-IN MODULES" : "内置模块" }
    static var customSkills: String { isEN ? "CUSTOM SKILLS" : "自定义技能" }
    static var system: String { "SYSTEM" }
    static func activeCount(_ n: Int) -> String { isEN ? "\(n) active" : "\(n) 个已激活" }

    // MARK: Profile / Persona
    static var configuration: String { isEN ? "CONFIGURATION" : "配置" }
    static var aiPersona: String { isEN ? "AI Persona" : "AI 人设" }
    static var personaSubtitle: String { isEN ? "Define how your intelligence interacts. These settings shape the soul of the machine." : "定义 AI 的交互方式，这些设置塑造了机器的灵魂。" }
    static var aiName: String { isEN ? "AI Name" : "AI 名字" }
    static var personality: String { isEN ? "Personality" : "性格" }
    static var speakingStyle: String { isEN ? "Speaking Style" : "说话风格" }
    static var personalityPlaceholder: String { isEN ? "Warm, humorous, professional..." : "温柔、幽默、专业…" }
    static var stylePlaceholder: String { isEN ? "Like a friend chat..." : "像朋友聊天…" }
    static var resetToDefault: String { isEN ? "Reset to Default" : "恢复默认" }

    // MARK: Profile / Memory
    static var longTermStorage: String { isEN ? "LONG-TERM STORAGE" : "长期存储" }
    static var userMemory: String { isEN ? "User Memory" : "用户记忆" }
    static func memoryItems(_ n: Int) -> String { isEN ? "\(n) items" : "\(n) 条" }
    static var noMemories: String { isEN ? "No memories yet" : "暂无记忆" }
    static var memoryHint: String { isEN ? "Say \"remember...\" in chat or add manually below" : "在聊天中说「记住…」或在下方手动添加" }
    static var addMemoryPlaceholder: String { isEN ? "Manually add a fact to memory..." : "手动添加一条记忆..." }
    static var clearAllMemory: String { isEN ? "Clear Memory" : "清空记忆" }
    static var clearConfirmTitle: String { isEN ? "Clear all memory?" : "确定要清空所有记忆吗？" }
    static var clearConfirmMessage: String { isEN ? "This action cannot be undone" : "此操作不可撤销" }
    static var cancel: String { isEN ? "Cancel" : "取消" }
    static var clear: String { isEN ? "Clear" : "清空" }

    // MARK: Skill Creator
    static var createSkill: String { isEN ? "Create Skill" : "创建技能" }
    static var describeSkill: String { isEN ? "Describe your skill" : "描述你想要的技能" }
    static var skillIntentHint: String { isEN ? "Tell the AI what role you want it to play and what it should be good at. The AI will refine the skill through a few questions." : "告诉 AI 你想让它扮演什么角色、擅长什么。AI 会通过几个问题帮你完善技能定义。" }
    static var skillIntentPlaceholder: String { isEN ? "e.g. A Swift/iOS development assistant following Apple HIG..." : "例如：一个擅长 Swift/iOS 开发的助手，遵循 Apple HIG..." }
    static var analyzing: String { isEN ? "Analyzing..." : "分析中..." }
    static var nextStepInterview: String { isEN ? "Next: AI Interview" : "下一步：AI 访谈" }
    static var clarifyInterview: String { isEN ? "Clarify Interview" : "澄清访谈" }
    static var interviewHint: String { isEN ? "Answer the AI's questions to refine your skill. You can skip to generate directly." : "回答 AI 的问题，帮助完善技能。可以跳过直接生成。" }
    static var replyPlaceholder: String { isEN ? "Answer the question..." : "回答问题..." }
    static var skipAndGenerate: String { isEN ? "Skip & Generate" : "跳过，直接生成" }
    static var generatingDraft: String { isEN ? "Generating skill draft..." : "正在生成技能草稿..." }
    static var generatingDraftHint: String { isEN ? "AI is creating the skill definition based on the interview" : "AI 正在根据访谈内容创建技能定义" }
    static var previewAndEdit: String { isEN ? "Preview & Edit" : "预览和编辑" }
    static var skillName: String { isEN ? "Name" : "名称" }
    static var skillNamePlaceholder: String { isEN ? "Skill name" : "技能名称" }
    static var skillDescription: String { isEN ? "Description" : "描述" }
    static var skillDescPlaceholder: String { isEN ? "One-line description" : "一句话描述" }
    static var skillInstructions: String { isEN ? "Instructions" : "指令内容" }
    static var regenerate: String { isEN ? "Regenerate" : "重新生成" }
    static var saveSkill: String { isEN ? "Save Skill" : "保存技能" }
    static var generateFailed: String { isEN ? "Generation failed, please retry" : "生成失败，请重试" }
    static var you: String { isEN ? "You" : "你" }
    static var stepDescribe: String { isEN ? "Describe" : "描述" }
    static var stepInterview: String { isEN ? "Interview" : "访谈" }
    static var stepGenerate: String { isEN ? "Generate" : "生成" }
    static var stepSave: String { isEN ? "Save" : "保存" }

    // MARK: Profile / App Settings
    static var appSettings: String { isEN ? "SETTINGS" : "设置" }
    static var appSettingsTitle: String { isEN ? "App" : "应用" }
    static var languageLabel: String { isEN ? "Language" : "语言" }
    static var themeLabel: String { isEN ? "Theme" : "主题" }

    // MARK: Profile / App Info
    static var appInfoLabel: String { isEN ? "ABOUT" : "关于" }
    static var appInfoTitle: String { isEN ? "App Info" : "应用信息" }
    static var appBrandName: String { "聆拓 Lynto" }
    static var appTagline: String { isEN ? "Connecting AI with tools — your personal local intelligence." : "连接 AI 与工具，打造属于你的本地智能。" }
    static var versionLabel: String { isEN ? "Version" : "版本" }
    static var buildLabel: String { isEN ? "Build" : "构建号" }
    static var privacyPolicy: String { isEN ? "Privacy Policy" : "隐私政策" }
    static var officialWebsite: String { isEN ? "Official Website" : "官方网站" }
    static var contactSupport: String { isEN ? "Contact Support" : "联系支持" }
    static var copyrightText: String { isEN ? "© 2024–2026 FJSAND. All rights reserved." : "© 2024–2026 FJSAND 版权所有" }

    // MARK: Models / Import Guide
    static var importGuideTitle: String { isEN ? "How to Import Models" : "如何导入模型" }
    static var importGuideSubtitle: String { isEN ? "Choose any of the three methods below to get a model running on-device." : "任选下方一种方式，将模型部署到本机运行。" }
    static var importMethod1Title: String { isEN ? "In-App Download (Recommended)" : "App 内直接下载（推荐）" }
    static var importMethod1Body: String { isEN ? "Pick a model on this page and tap Download. Lynto fetches weights from hf-mirror.com and auto-loads when finished." : "在本页选择一个模型，点击下载按钮。Lynto 会自动从 hf-mirror.com 拉取权重，下载完成后自动加载。" }
    static var importMethod2Title: String { isEN ? "Pre-bundle into the App" : "预置到 App Bundle（离线）" }
    static var importMethod2Body: String { isEN ? "Use huggingface-cli to download weights, drag the folder into the Xcode project root (Create folder references), then rebuild." : "使用 huggingface-cli 下载权重，把文件夹拖进 Xcode 工程根目录（勾选 Create folder references），重新编译即可。" }
    static var importMethod3Title: String { isEN ? "Transfer via Finder" : "通过 Finder 传输" }
    static var importMethod3Body: String { isEN ? "First, tap a link below to download the model. Then connect iPhone to Mac → open Finder → Files tab → find Lynto → drop the model folder into Documents. Restart the app to detect it." : "先点击下方链接下载模型。然后 iPhone 连接 Mac → 打开 Finder → 文件标签页 → 找到 Lynto → 把模型文件夹拖进 Documents。重启 App 自动识别。" }
    static var importMethod3LinkLabel: String { isEN ? "Recommended model" : "推荐模型" }
    static var importDoneButton: String { isEN ? "Got it" : "我知道了" }
    static var importGuideHelp: String { isEN ? "Import Guide" : "导入指南" }
}
