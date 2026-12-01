pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// AI state for the shell: Spotlight's Ask mode and the AI menu in the menu bar.
// The work is done by command-line tools: osprey-ask (Claude or Ollama), osprey-doctor (GPU), osprey-agent.
Singleton {
    id: ai

    // Current answer (streamed).
    property string answer: ""
    property string source: ""
    property string error: ""
    property bool needsSetup: false
    property bool busy: false

    // Status for the AI menu.
    property var status: ({ backend: "none", model: "", key: false, ollama: false, models: [], loaded: [] })
    property var gpu: ({ vendor: "", name: "", used: 0, total: 0 })
    property var sessions: []          // recent agent sessions, newest first

    property var pending: null
    function ask(prompt, context, image, task) {
        answer = ""; source = ""; error = ""; needsSetup = false; busy = true
        pending = JSON.stringify({ prompt: prompt || "", context: context || "", image: image || "", task: task || "" })
        if (asker.running) { asker.running = false; Qt.callLater(() => asker.running = true) }
        else asker.running = true
    }
    function stop() { asker.running = false; busy = false }
    function refresh() { statusProc.running = true; gpuProc.running = true; runningProc.running = true }

    // Agent sessions running now (osprey-agent puts each in a systemd scope with its limits).
    property var running: []      // [{ unit, agent, memory (bytes) }]
    Process {
        id: runningProc
        command: ["sh", "-c", "systemctl --user show 'osprey-agent-*.scope' -p Id -p MemoryCurrent -p ActiveState 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const block of text.split(/\n\s*\n/)) {
                    const f = {}
                    for (const l of block.split("\n")) { const i = l.indexOf("="); if (i > 0) f[l.slice(0, i)] = l.slice(i + 1) }
                    if (f.Id && f.ActiveState === "active")
                        out.push({ unit: f.Id, agent: f.Id.split("-")[2] ?? "agent", memory: Number(f.MemoryCurrent) || 0 })
                }
                ai.running = out
            }
        }
    }

    function undo(pre) { Quickshell.execDetached(["osprey-agent", "undo", String(pre)]) }

    Process {
        id: asker
        command: ["osprey-ask", "--json"]
        stdinEnabled: true
        onStarted: write(ai.pending + "\n")
        stdout: SplitParser {
            onRead: line => {
                let m
                try { m = JSON.parse(line) } catch (e) { return }
                if (m.source) ai.source = m.source
                if (m.t) ai.answer += m.t
                if (m.error) { ai.error = m.error; ai.needsSetup = !!m.setup; ai.busy = false }
                if (m.done) ai.busy = false
            }
        }
        onExited: ai.busy = false
    }
    Process {
        id: statusProc
        command: ["osprey-ask", "--status"]
        stdout: StdioCollector { onStreamFinished: { try { ai.status = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        id: gpuProc
        command: ["osprey-doctor", "--gpu-json"]
        stdout: StdioCollector { onStreamFinished: { try { ai.gpu = JSON.parse(text) } catch (e) {} } }
    }

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/osprey/agent-sessions.jsonl"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const out = []
            for (const l of text().split("\n")) { try { if (l) out.push(JSON.parse(l)) } catch (e) {} }
            ai.sessions = out.reverse().slice(0, 6)
        }
    }
}
