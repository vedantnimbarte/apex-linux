import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

Page {
    id: page
    title: I18n.tr("AI")

    property var keys: ({})
    property string index: ""       // osprey-index status line
    property bool hasIndex: false
    FileView {
        path: Theme.home + "/.local/state/osprey/keys.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { page.keys = JSON.parse(text()) } catch (e) { page.keys = {} } }
    }
    Process {
        id: indexProbe
        running: true
        command: ["sh", "-c", "command -v osprey-index >/dev/null && osprey-index status 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: { page.index = text.trim(); page.hasIndex = /files/.test(text) } }
    }
    Timer { interval: 5000; running: true; repeat: true; onTriggered: indexProbe.running = true }

    Caption {
        visible: !Theme.allows("cloudAI") || !Theme.allows("agents")
        text: !Theme.allows("cloudAI") && !Theme.allows("agents") ? I18n.tr("Your administrator allows only AI that runs on this computer, and no coding agents.")
            : !Theme.allows("cloudAI") ? I18n.tr("Your administrator allows only AI that runs on this computer: Claude isn't available.")
            : I18n.tr("Your administrator has turned coding agents off.")
    }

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
            detail: I18n.tr("Pick one under Models on this computer, or type any Ollama model name.")
            Field { implicitWidth: 160; text: Theme.prefs.aiLocalModel; onAccepted: t => t.trim() && Theme.set("aiLocalModel", t.trim()) }
        }
        SRow {
            label: I18n.tr("API keys")
            detail: ["ANTHROPIC_API_KEY:Anthropic", "OPENAI_API_KEY:OpenAI", "GEMINI_API_KEY:Google"]
                    .map(k => k.split(":")[1] + (page.keys[k.split(":")[0]] ? " ✓" : " —")).join("   ")
            Button { text: I18n.tr("Edit…"); onClicked: Quickshell.execDetached(["osprey-terminal", "--title", "API Keys", "--", "osprey-agent", "keys"]) }
        }
    }
    Caption { text: I18n.tr("Keys are kept in your login keyring, never in files.") }

    // ---- models on this computer (Ollama): download, use, remove; does each fit the GPU or memory?
    // Sizes are Ollama's downloads (about the memory a model needs, plus a little while it runs).
    readonly property var suggested: [
        ["gemma3:1b", 0.8, I18n.tr("Smallest; quick answers")], ["gemma3:4b", 3.3, I18n.tr("Good everyday model")],
        ["qwen3:8b", 5.2, I18n.tr("Stronger reasoning")], ["gemma3:12b", 8.1, I18n.tr("Better writing and images")],
        ["qwen3:14b", 9.3, I18n.tr("Stronger still")], ["gpt-oss:20b", 14, I18n.tr("Open model from OpenAI")],
        ["gemma3:27b", 17, I18n.tr("Largest Gemma")], ["qwen3:32b", 20, I18n.tr("Largest here; needs a big GPU")]]
    property bool hasOllama: false
    property var models: ({})          // installed: name -> size in GB
    property real vram: 0              // GB of graphics memory (dedicated GPUs)
    property real ram: 0               // GB of memory
    property var pulling: ({})         // name -> true while downloading
    function fit(gb) {
        if (vram > 0 && gb * 1.2 <= vram) return [I18n.tr("Fits your graphics card"), Theme.green]
        // Ollama splits what doesn't fit between the graphics card and memory: slower, but it runs
        if (gb * 1.3 <= ram * 0.7 + vram) return [vram > 0 ? I18n.tr("Runs partly on the processor (slower)") : I18n.tr("Runs on the processor (slower)"), Theme.textDim]
        return [I18n.tr("Too big for this computer"), Theme.red]
    }
    function ollama(args) { const p = ollamaRun.createObject(page, { command: ["ollama"].concat(args) }); p.running = true }
    function pull(name) { const b = Object.assign({}, pulling); b[name] = true; pulling = b; ollama(["pull", name]) }
    Component { id: ollamaRun; Process { onExited: { page.pulling = ({}); modelsProbe.running = true; destroy() } } }
    Process {
        id: modelsProbe
        running: true
        // installed models ("NAME ID SIZE UNIT MODIFIED"), then GPU memory and RAM
        command: ["sh", "-c", "command -v ollama >/dev/null && echo has && ollama list 2>/dev/null | tail -n +2 | awk '{print \"model\", $1, $3, $4}'; "
            + "echo vram $(osprey-doctor --gpu-json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get(\"total\", 0))' 2>/dev/null); "
            + "awk '/MemTotal/ {print \"ram\", $2}' /proc/meminfo"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {}
                page.hasOllama = false
                for (const l of text.split("\n")) {
                    const p = l.split(" ")
                    if (p[0] === "has") page.hasOllama = true
                    else if (p[0] === "model") m[p[1]] = parseFloat(p[2]) / (p[3] === "MB" ? 1024 : 1)
                    else if (p[0] === "vram") page.vram = (parseFloat(p[1]) || 0) / 1024
                    else if (p[0] === "ram") page.ram = (parseFloat(p[1]) || 0) / 1048576
                }
                page.models = m
            }
        }
    }
    readonly property var modelRows: suggested.map(s => s[0]).concat(Object.keys(models).filter(n => !suggested.some(s => s[0] === n)))

    Header { text: I18n.tr("Models on this computer") }
    Group {
        visible: !page.hasOllama
        SRow {
            label: I18n.tr("Ollama isn't installed")
            detail: I18n.tr("It runs AI models on this computer: private, and works offline.")
            Button { text: I18n.tr("Install"); primary: true; onClicked: Quickshell.execDetached(["osprey-get", "install", "ollama"]) }
        }
    }
    Group {
        visible: page.hasOllama
        Repeater {
            model: page.hasOllama ? page.modelRows : []
            delegate: SRow {
                id: modelRow
                required property string modelData
                readonly property var info: page.suggested.find(s => s[0] === modelData)
                readonly property bool have: page.models[modelData] !== undefined
                readonly property real gb: have ? page.models[modelData] : info[1]
                readonly property bool current: Theme.prefs.aiLocalModel === modelData
                label: modelData + (current ? "  ✓" : "")
                detail: (info ? info[2] + " · " : "") + I18n.tr("about") + " " + gb.toFixed(1) + " GB · " + page.fit(gb)[0]
                Button {
                    visible: modelRow.have && !modelRow.current
                    text: I18n.tr("Use")
                    onClicked: Theme.set("aiLocalModel", modelRow.modelData)
                }
                Button {
                    visible: modelRow.have
                    text: I18n.tr("Remove")
                    destructive: true
                    onClicked: page.ollama(["rm", modelRow.modelData])
                }
                Button {
                    visible: !modelRow.have
                    text: page.pulling[modelRow.modelData] ? I18n.tr("Downloading…") : I18n.tr("Download")
                    enabled: !page.pulling[modelRow.modelData]
                    onClicked: page.pull(modelRow.modelData)
                }
            }
        }
    }
    Caption {
        visible: page.hasOllama
        text: (page.vram > 0 ? I18n.tr("Graphics memory") + " " + page.vram.toFixed(0) + " GB, " : "") + I18n.tr("memory") + " "
              + page.ram.toFixed(0) + " GB. " + I18n.tr("Ask uses the model marked ✓.")
    }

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
            detail: I18n.tr("Agents get Osprey's tools (osprey-mcp): windows, settings, notifications, screenshots, installs.")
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
            detail: "For `osprey-agent --sandbox`. Allowlist: AI providers, GitHub and package registries (edit ~/.config/osprey/agent-allow.txt)."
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
                onClicked: Quickshell.execDetached(["osprey-get", "install", "semantic-search"])
            }
            Button { visible: page.hasIndex; text: I18n.tr("Index Now"); onClicked: Quickshell.execDetached(["systemctl", "--user", "start", "osprey-index.service"]) }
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
