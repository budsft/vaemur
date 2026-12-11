import QtQuick
import io.github.budsft.vaemur

// Development aid, loaded only when VAEMUR_CAPTURE is set:
//   VAEMUR_CAPTURE="/out/dir|wait 500;add;toggle 0;frames start 12 100;quit"
// Commands: wait ms · shot name · frames name count intervalMs · add ·
// toggle row · group index · view name · set key value · open settings|
// timer|group · close · quit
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
