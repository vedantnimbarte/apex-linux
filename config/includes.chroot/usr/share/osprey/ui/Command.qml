import QtQuick
import Quickshell.Io

// Runs a command and reports done(ok, output) with stdout and stderr together. `error` is the last line
// of the last failure ("" after success or a cancelled password prompt). root(args) runs System Settings'
// root helper through pkexec. A `secret` (password) goes to stdin, never on the command line.
Process {
    id: c
    property string error: ""
    property string secret: ""
    signal done(bool ok, string output)

    function run(argv, secret) {
        c.secret = secret ?? ""
        c.command = ["sh", "-c", "\"$@\" 2>&1; echo \"@@exit $?\"", "sh"].concat(argv)
        c.running = true
    }
    function root(args, secret) { run(["pkexec", "/usr/lib/osprey/settings-root"].concat(args), secret) }

    stdinEnabled: true
    onStarted: if (c.secret !== "") { write(c.secret + "\n"); c.secret = "" }
    stdout: StdioCollector {
        onStreamFinished: {
            const m = /@@exit (\d+)\s*$/.exec(text)
            const code = m ? Number(m[1]) : 1
            const out = text.replace(/@@exit \d+\s*$/, "").trim()
            // pkexec: 126 = password dialog dismissed.
            c.error = code === 0 || code === 126 ? "" : (out.split("\n").pop() || "That didn't work.")
            c.done(code === 0, out)
        }
    }
}
