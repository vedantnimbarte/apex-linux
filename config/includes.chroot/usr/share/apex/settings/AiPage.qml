import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

Page {
    id: page
    title: I18n.tr("AI")

    property var keys: ({})
    property string index: ""       // apex-index status line
    property bool hasIndex: false
    FileView {
        path: Theme.home + "/.local/state/apex/keys.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { page.keys = JSON.parse(text()) } catch (e) { page.keys = {} } }
    }
    Process {
        id: indexProbe
        running: true
        command: ["sh", "-c", "command -v apex-index >/dev/null && apex-index status 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: { page.index = text.trim(); page.hasIndex = /files/.test(text) } }
    }
    Timer { interval: 5000; running: true; repeat: true; onTriggered: indexProbe.running = true }

    Header { text: I18n.tr("Ask") }
    Group {
        SRow {
            label: I18n.tr("Answers come from")
            detail: I18n.tr("Auto uses Claude when an Anthropic key is saved, otherwise a model on this computer (Ollama).")
            Segmented {
                options: [["auto", "Auto"], ["claude", "Claude"], ["ollama", "This computer"]]
                value: Theme.prefs.aiBackend
                onPicked: v => Theme.set("aiBackend", v)
            }
        }
        SRow {
            label: I18n.tr("Claude model")
            Select {
                options: [["claude-opus-5-5", "Claude Opus 5.5"], ["claude-sonnet-5-5", "Claude Sonnet 5.5"],
                          ["claude-haiku-5-5", "Claude Haiku 5.5 (fastest)"], ["claude-fable-5-2", "Claude Fable 5.2"]]
                value: Theme.prefs.aiModel
                onPicked: v => Theme.set("aiModel", v)
            }
        }
        SRow {
            label: I18n.tr("Local model")
            detail: I18n.tr("Any Ollama model name, e.g. gemma3:4b, qwen3:8b.")
            Field { implicitWidth: 160; text: Theme.prefs.aiLocalModel; onAccepted: t => t.trim() && Theme.set("aiLocalModel", t.trim()) }
        }
        SRow {
            label: I18n.tr("API keys")
            detail: ["ANTHROPIC_API_KEY:Anthropic", "OPENAI_API_KEY:OpenAI", "GEMINI_API_KEY:Google"]
                    .map(k => k.split(":")[1] + (page.keys[k.split(":")[0]] ? " ✓" : " —")).join("   ")
            Button { text: I18n.tr("Edit…"); onClicked: Quickshell.execDetached(["apex-terminal", "--title", "API Keys", "--", "apex-agent", "keys"]) }
        }
    }
    Caption { text: I18n.tr("Keys are kept in your login keyring, never in files.") }

    Header { text: I18n.tr("Coding Agents") }
    Group {
        SRow {
            label: I18n.tr("Default agent")
            detail: I18n.tr("Started by `a` in a terminal and by ⌃⌘A.")
            Segmented {
                options: [["claude", "Claude Code"], ["codex", "Codex"], ["gemini", "Gemini"], ["opencode", "OpenCode"]]
                value: Theme.prefs.agent
                onPicked: v => Theme.set("agent", v)
            }
        }
        SRow {
            label: I18n.tr("Let agents use this computer")
            detail: I18n.tr("Agents get Apex's tools (apex-mcp): windows, settings, notifications, screenshots, installs.")
            Toggle { checked: Theme.prefs.mcp !== false; onToggled: on => Theme.set("mcp", on) }
        }
        SRow {
            label: I18n.tr("Memory limit per session")
            detail: I18n.tr("A runaway agent (or what it builds) can't freeze the computer.")
            Select {
                options: [["", "No limit"], ["50%", "Half of memory"], ["80%", "80% of memory"], ["90%", "90% of memory"]]
                value: Theme.prefs.agentMemory
                onPicked: v => Theme.set("agentMemory", v)
            }
        }
        SRow {
            label: I18n.tr("Processor limit per session")
            Select {
                options: [["", "No limit"], ["50%", "Half the cores"], ["75%", "Three quarters"]]
                value: Theme.prefs.agentCpu
                onPicked: v => Theme.set("agentCpu", v)
            }
        }
        SRow {
            label: I18n.tr("Network in sandboxed sessions")
            detail: "For `apex-agent --sandbox`. Allowlist: AI providers, GitHub and package registries (edit ~/.config/apex/agent-allow.txt)."
            Select {
                options: [["all", "Full access"], ["allowlist", "Allowlist only"], ["none", "No network"]]
                value: Theme.prefs.agentNetwork
                onPicked: v => Theme.set("agentNetwork", v)
            }
        }
    }

    Header { text: I18n.tr("Search by Meaning") }
    Group {
        SRow {
            label: I18n.tr("Find documents by what they're about")
            detail: page.hasIndex ? page.index : "Search also finds files in Documents, Desktop and Downloads by meaning (“tax receipts from March”). Indexed on this computer with a local model; nothing is uploaded."
            Button {
                visible: !page.hasIndex
                text: I18n.tr("Turn On")
                primary: true
                onClicked: Quickshell.execDetached(["apex-get", "install", "semantic-search"])
            }
            Button { visible: page.hasIndex; text: I18n.tr("Index Now"); onClicked: Quickshell.execDetached(["systemctl", "--user", "start", "apex-index.service"]) }
        }
    }

    Header { text: I18n.tr("Voice") }
    Group {
        SRow {
            label: I18n.tr("Dictation model")
            detail: I18n.tr("⌃⌘D: speak and the words are typed. Larger models are more accurate and slower.")
            Select {
                options: [["tiny", "Tiny"], ["base", "Base"], ["small", "Small"], ["medium", "Medium"], ["large-v3", "Large"]]
                value: Theme.prefs.dictationModel
                onPicked: v => Theme.set("dictationModel", v)
            }
        }
        SRow {
            label: I18n.tr("Language")
            Field { implicitWidth: 80; text: Theme.prefs.dictationLanguage; onAccepted: t => Theme.set("dictationLanguage", t.trim() || "auto") }
        }
        SRow {
            label: I18n.tr("Voice commands")
            detail: I18n.tr("⌃⌘V: say “open Firefox”, “dark mode”, “go to desktop 2”, “volume 40” — or ask anything.")
        }
    }
}
