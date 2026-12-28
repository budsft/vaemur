import QtQuick
import io.github.budsft.vaemur

// Development aid, loaded only when VAEMUR_CAPTURE is set:
//   VAEMUR_CAPTURE="/out/dir|wait 500;add;toggle 0;frames start 12 100;quit"
// Commands: wait ms · shot name · frames name count intervalMs · log text ·
// size · resize w h · add · custom ms · toggle row · reset row · plus row ms ·
// edit row · routine row presetIndex · stepsound row step sound · endsat row minute · light row level · prog row style · card row look ·
// digits row style ·
// color row value (#rrggbb, none, inherit) ·
// accent value · parts ring button card (0 or 1 each; the group's color) ·
// ownparts row [ring button card] (a timer's own; without them, its group's) ·
// group index · view name · focus row · set key value · open settings|timer|
// template|group · section n · tab n (the timer editor: 1 look, 3 steps) · sounds step (in the open editor) · close · click x y [right] · press x y ·
// move x y · release x y · wheel x y dy · hide · quit (x, y in window
// coordinates)
QtObject {
    id: cap
    property var window
    readonly property string dir: Native.devCapture.split("|")[0]
    readonly property var steps: (Native.devCapture.split("|")[1] || "").split(";").map(s => s.trim()).filter(s => s)
    property int step: 0
    property int frame: 0
    property int framesLeft: 0
    property string frameName: ""

    function save(name) {
        window.contentItem.grabToImage(r => r.saveToFile(cap.dir + "/" + name + ".png"))
    }

    function run() {
        if (step >= steps.length) return
        const p = steps[step++].split(" ")
        let delay = 30
        switch (p[0]) {
        case "wait": delay = parseInt(p[1]); break
        case "log": {
            const order = Ui.groups.map((g, gi) => g.name + "[" +
                Array.from({ length: g.count }, (_, t) => JSON.parse(App.timerJson(gi, t)).label).join(",") + "]")
            console.log("vaemur-capture:", p.slice(1).join(" "), "running", App.runningCount, order.join(" "))
            break
        }
        case "plus": App.addTime(App.currentGroup, +p[1], +p[2]); break
        case "edit": Ui.editTimer(+p[1]); delay = 500; break
        case "sounds": Ui.pickStepSound(+p[1]); delay = 400; break
        case "tab": Ui.editorTab = +p[1]; delay = 300; break
        case "routine": {
            const pr = Ui.settings.routines[+p[2]]
            App.setTimerRoutine(App.currentGroup, +p[1], JSON.stringify(pr))
            break
        }
        case "stepsound": {
            const r = JSON.parse(App.timerJson(App.currentGroup, +p[1])).routine
            r.steps[+p[2]].sound = p[3]
            App.setTimerRoutine(App.currentGroup, +p[1], JSON.stringify(r))
            break
        }
        case "endsat": App.setTimerEndsAt(App.currentGroup, +p[1], +p[2]); break
        case "light": App.setTimerLight(App.currentGroup, +p[1], p[2]); break
        case "prog": App.setTimerProgress(App.currentGroup, +p[1], p[2]); break
        case "card": App.setTimerCard(App.currentGroup, +p[1], p[2]); break
        case "digits": App.setTimerDigits(App.currentGroup, +p[1], p[2]); break
        case "color": App.setTimerColor(App.currentGroup, +p[1], p[2]); break
        case "parts": App.setGroupColorParts(App.currentGroup, p[1] === "1", p[2] === "1", p[3] === "1"); break
        case "ownparts":
            App.setTimerColorParts(App.currentGroup, +p[1], p.length < 5 ? ""
                : JSON.stringify({ ring: p[2] === "1", button: p[3] === "1", card: p[4] === "1" }))
            break
        case "accent": App.editGroup(App.currentGroup, Ui.group.name, Ui.group.icon, p[1]); break
        case "section": Ui.settingsSection = +p[1]; delay = 300; break
        case "resize": window.width = +p[1]; window.height = +p[2]; delay = 400; break
        case "size":
            console.log("vaemur-capture: window", window.width, "x", window.height,
                        "content", window.contentItem.width, "x", window.contentItem.height,
                        "dpr", window.devicePixelRatio)
            break
        case "click":
            Native.devPointer(window, 0, +p[1], +p[2], p[3] === "right" ? 2 : 1)
            Native.devPointer(window, 2, +p[1], +p[2], p[3] === "right" ? 2 : 1)
            delay = 120
            break
        case "wheel": Native.devWheel(window, +p[1], +p[2], +p[3]); delay = 300; break
        case "press": Native.devPointer(window, 0, +p[1], +p[2], 1); delay = 60; break
        case "move": Native.devPointer(window, 1, +p[1], +p[2], 1); delay = 16; break
        case "release": Native.devPointer(window, 2, +p[1], +p[2], 1); delay = 120; break
        case "shot": save(p[1]); delay = 150; break
        case "frames":
            frameName = p[1]; framesLeft = parseInt(p[2]); frame = 0
            framer.interval = parseInt(p[3])
            framer.start()
            return
        case "add": App.addTimer(App.currentGroup); break
        case "custom": App.addCustomTimer(App.currentGroup, "Quick", parseInt(p[1]), "inherit", false, true, true); break
        case "hide": window.close(); break
        case "toggle": App.toggle(App.currentGroup, parseInt(p[1])); break
        case "reset": App.reset(App.currentGroup, parseInt(p[1])); break
        case "group": App.currentGroup = parseInt(p[1]); break
        case "view": Ui.switchView(p[1]); delay = 300; break
        case "focus": Ui.focusTimer(+p[1]); delay = 400; break
        case "set": Ui.setSetting(p[1], p[2]); break
        case "open":
            if (p[1] === "settings") Ui.openSettings()
            else if (p[1] === "timer") Ui.newTimer()
            else if (p[1] === "template") Ui.editTemplate(App.currentGroup)
            else Ui.editGroup(App.currentGroup)
            delay = 400
            break
        case "close": Ui.closeSheet(); break
        case "quit": Ui.quit(); return
        }
        stepper.interval = Math.max(1, delay)
        stepper.start()
    }

    property Timer stepper: Timer { onTriggered: cap.run() }
    property Timer framer: Timer {
        repeat: true
        onTriggered: {
            cap.save(cap.frameName + "-" + (cap.frame < 10 ? "0" : "") + cap.frame)
            cap.frame++
            if (--cap.framesLeft <= 0) {
                stop()
                cap.stepper.interval = 200
                cap.stepper.start()
            }
        }
    }

    Component.onCompleted: {
        stepper.interval = 800
        stepper.start()
    }
}
