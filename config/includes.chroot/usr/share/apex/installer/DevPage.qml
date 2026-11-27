import QtQuick
import QtQuick.Layouts

// Setup Assistant: developer tools, coding agents, local AI and API keys. All optional; installed in
// the background after setup (apex-install-apps). Keys go to the login keyring at the first login.
Flickable {
    id: page
    readonly property string title: "Set Up for Development"
    readonly property string subtitle: "Optional. Everything installs in the background after setup."
    readonly property bool ready: true

    contentHeight: col.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    readonly property var agents: [
        ["claude-code", "claude", "Claude Code", "Anthropic's coding agent"],
        ["codex", "codex", "Codex", "OpenAI's coding agent"],
        ["gemini-cli", "gemini", "Gemini CLI", "Google's coding agent"],
        ["opencode", "opencode", "OpenCode", "Open-source agent for any model"],
    ]

    ColumnLayout {
        id: col
        width: page.width
        spacing: 6

        Choice {
            Layout.fillWidth: true
            icon: "applications-development"
            title: "Developer Tools"
            detail: "Docker, mise (Node, Ruby, Go…), uv (Python), build tools, lazydocker"
            selected: SetupState.dev
            note: selected ? "✓ Selected" : ""
            onClicked: SetupState.dev = !SetupState.dev
        }

        Text {
            Layout.topMargin: 8
            text: "Coding agents (run with a in a terminal, or ⌘⌃A)"
            color: Style.dim
            font { family: Style.font; pixelSize: 12; weight: Font.DemiBold }
        }
        Repeater {
            model: page.agents
            delegate: Choice {
                required property var modelData
                Layout.fillWidth: true
                icon: "utilities-terminal"
                title: modelData[2]
                detail: modelData[3]
                selected: SetupState.apps.includes(modelData[0])
                note: selected ? (SetupState.agent === modelData[1] ? "✓ Default" : "✓") : ""
                onClicked: SetupState.toggleAgent(modelData[0], modelData[1])
            }
        }

        Text {
            Layout.topMargin: 8
            text: "On this computer"
            color: Style.dim
            font { family: Style.font; pixelSize: 12; weight: Font.DemiBold }
        }
        Choice {
            Layout.fillWidth: true
            icon: "starred"
            title: "Local AI"
            detail: "Ollama with Gemma 3 (about 4 GB). Spotlight can answer without the internet."
            selected: SetupState.apps.includes("ollama")
            note: selected ? "✓ Selected" : ""
            onClicked: SetupState.toggleApp("ollama")
        }
        Choice {
            Layout.fillWidth: true
            icon: "audio-input-microphone"
            title: "Dictation"
            detail: "Press ⌘⌃D and speak; Whisper types it for you, privately (about 300 MB)."
            selected: SetupState.apps.includes("dictation")
            note: selected ? "✓ Selected" : ""
            onClicked: SetupState.toggleApp("dictation")
        }

        Text {
            Layout.topMargin: 8
            text: "API keys (optional; stored in your keychain, change them later with “API Keys” in Spotlight)"
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Style.dim
            font { family: Style.font; pixelSize: 12; weight: Font.DemiBold }
        }
        Field {
            Layout.fillWidth: true
            placeholder: "Anthropic API key (Claude: Spotlight Ask, Claude Code)"
            password: true
            onTextChanged: SetupState.keys = Object.assign({}, SetupState.keys, { ANTHROPIC_API_KEY: text })
        }
        Field {
            Layout.fillWidth: true
            placeholder: "OpenAI API key (Codex)"
            password: true
            onTextChanged: SetupState.keys = Object.assign({}, SetupState.keys, { OPENAI_API_KEY: text })
        }
        Field {
            Layout.fillWidth: true
            placeholder: "Gemini API key (Gemini CLI)"
            password: true
            onTextChanged: SetupState.keys = Object.assign({}, SetupState.keys, { GEMINI_API_KEY: text })
        }
        Item { implicitHeight: 4 }
    }
}
