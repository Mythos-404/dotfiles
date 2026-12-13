pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property bool available: true
    readonly property bool busy: process.running || debounce.running
    property string expression: ""
    property string result: ""
    property string lastError: ""
    property string runningExpression: ""
    property bool validating: true
    property bool timedOut: false

    function calculate(value: string): void {
        expression = value;
        result = "";
        lastError = "";
        debounce.restart();
    }

    function validExpression(text: string): bool {
        if (text.length > 8192 || /[+*/^=,\-]$/.test(text))
            return false;
        const stack = [];
        const matching = {
            ")": "(",
            "]": "[",
            "}": "{"
        };
        for (const character of text) {
            if ("([{".includes(character))
                stack.push(character);
            else if (")]}".includes(character) && stack.pop() !== matching[character])
                return false;
        }
        return stack.length === 0;
    }

    function fail(message: string): bool {
        lastError = message;
        result = "";
        validating = false;
        return false;
    }

    function runCalculator(terse: bool): bool {
        const arguments = [Config.executable("qalc"), "--defaults", "--time", "1500", "--set", "save config no", "--set", "save definitions no"];
        if (terse)
            arguments.push("-t");
        arguments.push("--", runningExpression);
        process.command = arguments;
        timedOut = false;
        process.running = true;
        deadline.restart();
        return true;
    }

    function start(): void {
        if (process.running || !expression.trim())
            return;
        runningExpression = expression.trim();
        if (!validExpression(runningExpression)) {
            fail("Incomplete or oversized calculation");
            return;
        }
        validating = true;
        runCalculator(false);
    }

    Timer {
        id: debounce
        interval: 180
        onTriggered: root.start()
    }

    Timer {
        id: deadline
        interval: 4000
        onTriggered: {
            if (process.running) {
                root.timedOut = true;
                process.signal(9);
            } else {
                root.fail("Calculation timed out or could not start");
            }
        }
    }

    Process {
        id: process
        environment: ({
                LC_ALL: "C.UTF-8",
                XDG_CONFIG_HOME: Config.stateDirectory + "/qalculate"
            })

        stdout: StdioCollector {
            id: output
        }

        stderr: StdioCollector {
            id: errors
        }

        onExited: (code, status) => {
            deadline.stop();
            const stale = root.runningExpression !== root.expression.trim();
            const wasTimedOut = root.timedOut;
            root.timedOut = false;

            if (stale) {
                Qt.callLater(root.start);
                return;
            }

            if (wasTimedOut || code !== 0 || errors.text.trim() || /(?:^|\n)\s*(?:warning|error):/i.test(output.text)) {
                root.fail(wasTimedOut ? "Calculation timed out" : "Invalid calculation or calculator unavailable");
                return;
            }

            if (root.validating) {
                root.validating = false;
                root.runCalculator(true);
                return;
            }

            if (output.text.trim()) {
                root.result = output.text.trim();
                root.lastError = "";
                return;
            }

            root.fail("Empty calculator output");
        }
    }

    IpcHandler {
        target: "calc"

        function calculate(expression: string): void {
            root.calculate(expression);
        }

        function status(): string {
            return JSON.stringify({
                expression: root.expression,
                result: root.result,
                busy: root.busy,
                error: root.lastError
            });
        }
    }
}
