pragma Singleton
import QtQuick

QtObject {
    readonly property string assetBase: "qrc:/qt/qml/io/github/budsft/vaemur/assets/"
    readonly property url logo: assetBase + "icons/vaemur.png"

    readonly property var groupIcons: [
        { key: "general", name: "General" },
        { key: "cooking", name: "Cooking" },
        { key: "baking", name: "Baking" },
        { key: "coffee", name: "Coffee & tea" },
        { key: "study", name: "Study" },
        { key: "tomato", name: "Pomodoro" },
        { key: "reading", name: "Reading" },
        { key: "work", name: "Work" },
        { key: "code", name: "Code" },
        { key: "fitness", name: "Fitness" },
        { key: "breathe", name: "Breathe" },
        { key: "meditation", name: "Meditation" },
        { key: "sleep", name: "Sleep" },
        { key: "laundry", name: "Laundry" },
        { key: "plants", name: "Plants" },
        { key: "medicine", name: "Medicine" },
        { key: "gaming", name: "Gaming" }
    ]

    readonly property var accents: [
        "#8b5cf6", "#6366f1", "#0ea5e9", "#14b8a6", "#10b981",
        "#84cc16", "#eab308", "#f97316", "#ef4444", "#ec4899"
    ]

    readonly property var animations: [
        { key: "ripple", name: "Ripple Bloom", hint: "Soft rings bloom outward" },
        { key: "comet", name: "Comet Sweep", hint: "A comet draws the ring" },
        { key: "iris", name: "Iris", hint: "Aperture blades open" },
        { key: "embers", name: "Ember Burst", hint: "Sparks fly and fade" },
        { key: "liquid", name: "Liquid Rise", hint: "The dial fills and drains" },
        { key: "aurora", name: "Aurora Sweep", hint: "A shimmer circles the ring" },
        { key: "orbit", name: "Orbit Converge", hint: "Dots spiral into the ring" },
        { key: "cascade", name: "Digit Cascade", hint: "Digits roll into place" },
        { key: "breath", name: "Breath", hint: "The dial inhales" },
        { key: "constellation", name: "Constellation", hint: "Stars link into a ring" }
    ]

    // Keep in step with PROGRESS_STYLES in src/model.rs.
    // Rings first, then shapes (whole other pictures of the time left;
    // `below` puts the time under the picture instead of inside it).
    readonly property var progressStyles: [
        { key: "classic", name: "Classic", hint: "A clean, still ring" },
        { key: "electric", name: "Electric", hint: "Lightning crackles along the ring" },
        { key: "plasma", name: "Plasma", hint: "Molten energy swirls and flows" },
        { key: "flame", name: "Flame", hint: "The ring burns" },
        { key: "neon", name: "Neon", hint: "A buzzing tube streaming data" },
        { key: "aurora", name: "Northern lights", hint: "Curtains of light drift up" },
        { key: "stardust", name: "Stardust", hint: "A river of twinkling stars" },
        { key: "heartbeat", name: "Heartbeat", hint: "A pulse runs with every beat" },
        { key: "wave", name: "Wave", hint: "Liquid, rolling with waves" },
        { key: "hourglass", name: "Hourglass", hint: "Sand pours from the top bulb into a pile", shape: true, below: true },
        { key: "moon", name: "Moon", hint: "A moon waning from full to new", shape: true, below: true },
        { key: "candle", name: "Candle", hint: "A candle burning down; out when time is up", shape: true, below: true },
        { key: "potion", name: "Potion", hint: "A flask of glowing liquid running low", shape: true, below: true },
        { key: "sunset", name: "Sunset", hint: "The sun crosses the sky into night", shape: true, below: true },
        { key: "segments", name: "Segments", hint: "Sixty lights going dark one by one", shape: true },
        { key: "disc", name: "Disc", hint: "A shrinking wedge, like a kitchen time-timer", shape: true, below: true },
        { key: "breath", name: "Breath", hint: "An orb to breathe with: it grows as you breathe in", shape: true, below: true }
    ]

    function progressInfo(key) {
        for (const s of progressStyles) if (s.key === key) return s
        return progressStyles[0]
    }
    function progressIsShape(key) { return !!progressInfo(key).shape }
    function progressTextBelow(key) { return !!progressInfo(key).below }

    // Routines to start from: [label, seconds] steps, rounds (0 = until
    // stopped).
    readonly property var routinePresets: [
        { name: "Pomodoro", hint: "Four focus sessions with short breaks, then a long one", rounds: 1,
          steps: [["Focus", 1500], ["Short break", 300], ["Focus", 1500], ["Short break", 300],
                  ["Focus", 1500], ["Short break", 300], ["Focus", 1500], ["Long break", 900]] },
        { name: "Box breathing", hint: "In, hold, out, hold: four counts each", rounds: 6,
          steps: [["Inhale", 4], ["Hold", 4], ["Exhale", 4], ["Hold", 4]] },
        { name: "4-7-8 breathing", hint: "A calming breath before sleep", rounds: 4,
          steps: [["Inhale", 4], ["Hold", 7], ["Exhale", 8]] },
        { name: "Calm breathing", hint: "Slow, even breaths", rounds: 10,
          steps: [["Inhale", 5], ["Exhale", 5]] },
        { name: "Meditation", hint: "A bell to settle in, and one to come back", rounds: 1,
          steps: [["Settle", 60], ["Meditate", 600], ["Return", 60]] },
        { name: "Stretching", hint: "Hold each stretch, rest between", rounds: 8,
          steps: [["Stretch", 30], ["Rest", 10]] },
        { name: "HIIT", hint: "Hard work, short rest", rounds: 8,
          steps: [["Work", 40], ["Rest", 20]] },
        { name: "Eye breaks (20-20-20)", hint: "Every 20 minutes, look far away for 20 seconds", rounds: 0,
          steps: [["Screen time", 1200], ["Look far away", 20]] }
    ]

    /// "90", "1:30", "1m30s", "25m", "1h 5m", "0:00:45" -> ms; -1 if unreadable.
    /// A bare number is seconds.
    function parseDuration(text) {
        const t = String(text).trim().toLowerCase()
        if (!t.length)
            return -1
        let m = t.match(/^(\d+):(\d{1,2})(?::(\d{1,2}))?$/)
        if (m)
            return m[3] !== undefined ? ((+m[1] * 60 + +m[2]) * 60 + +m[3]) * 1000 : (+m[1] * 60 + +m[2]) * 1000
        if (/^\d+(\.\d+)?$/.test(t))
            return Math.round(+t * 1000)
        m = t.match(/^(?:(\d+(?:\.\d+)?)\s*h(?:ours?|rs?)?)?\s*(?:(\d+(?:\.\d+)?)\s*m(?:in(?:utes?|s)?)?)?\s*(?:(\d+(?:\.\d+)?)\s*s(?:ec(?:onds?|s)?)?)?$/)
        if (m && (m[1] || m[2] || m[3]))
            return Math.round(((+(m[1] || 0)) * 3600 + (+(m[2] || 0)) * 60 + (+(m[3] || 0))) * 1000)
        return -1
    }

    /// 4000 -> "0:04", 1500000 -> "25:00", 3900000 -> "1:05:00".
    function formatShort(ms) {
        const s = Math.max(0, Math.round(ms / 1000))
        const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60
        return h > 0 ? h + ":" + pad(m) + ":" + pad(sec) : m + ":" + pad(sec)
    }

    // Keep in step with CARD_LOOKS in src/model.rs. Dark looks switch the
    // card to light text; moving ones animate while their timer runs.
    readonly property var cardLooks: [
        { key: "plain", name: "Plain", hint: "The clean, flat card" },
        { key: "glass", name: "Glass", hint: "Frosted glass catching the light" },
        { key: "silk", name: "Silk", hint: "Soft folds of the accent's hues", moves: true },
        { key: "tide", name: "Tide", hint: "Water that drains as time runs down", moves: true },
        { key: "nightsky", name: "Night sky", hint: "Stars, a nebula, the odd shooting star", dark: true, moves: true },
        { key: "synthwave", name: "Synthwave", hint: "A neon grid under a striped sun", dark: true, moves: true },
        { key: "blueprint", name: "Blueprint", hint: "A technical drawing in white ink", dark: true, moves: true },
        { key: "topo", name: "Topography", hint: "Contour lines of an imagined land" },
        { key: "bokeh", name: "Bokeh", hint: "Soft out-of-focus lights", moves: true }
    ]

    function cardLook(key) {
        for (const c of cardLooks) if (c.key === key) return c
        return cardLooks[0]
    }
    function cardName(key) {
        if (key === "random") return "Random"
        if (key === "inherit") return "Default"
        return cardLook(key).name
    }
    function cardIsDark(key) { return !!cardLook(key).dark }
    function cardMoves(key) { return !!cardLook(key).moves }

    /// The look a timer's card shows: its own choice, else its group
    /// template's, else the global one. Random picks a look from `seed`.
    function resolveCard(own, template, global, seed) {
        let k = own && own !== "inherit" ? own : (template && template !== "inherit" ? template : global)
        if (k === "random") {
            const n = cardLooks.length - 1
            return cardLooks[1 + ((Math.abs(Math.floor(seed)) % n) + n) % n].key
        }
        return cardLooks.some(c => c.key === k) ? k : "plain"
    }

    function progressName(key) {
        if (key === "random") return "Random"
        if (key === "inherit") return "Default"
        for (const s of progressStyles) if (s.key === key) return s.name
        return key
    }

    /// The style a timer shows: its own choice, else its group template's,
    /// else the global one. Random picks an animated style from `seed`, so a
    /// timer keeps one look per start.
    function resolveProgress(own, template, global, seed) {
        let k = own && own !== "inherit" ? own : (template && template !== "inherit" ? template : global)
        if (k === "random") {
            const n = progressStyles.length - 1
            return progressStyles[1 + ((Math.abs(Math.floor(seed)) % n) + n) % n].key
        }
        return progressStyles.some(s => s.key === k) ? k : "classic"
    }

    /// The accent turned a little around the color wheel, for two-tone effects.
    function shiftHue(c, turn) {
        if (c.hslHue < 0)
            return c
        return Qt.hsla((c.hslHue + turn + 1) % 1, c.hslSaturation, Math.min(0.75, c.hslLightness + 0.06), c.a)
    }

    // Keep in step with CHIMES in src/model.rs.
    readonly property var chimes: [
        { key: "classic", name: "Classic", category: "Bells" },
        { key: "softbell", name: "Soft bell", category: "Bells" },
        { key: "crystal", name: "Crystal", category: "Bells" },
        { key: "marimba", name: "Marimba", category: "Bells" },
        { key: "bowl", name: "Singing bowl", category: "Bells" },
        { key: "musicbox", name: "Music box", category: "Bells" },
        { key: "windchime", name: "Wind chimes", category: "Bells" },
        { key: "pulse", name: "Pulse", category: "Futuristic" },
        { key: "holo", name: "Hologram", category: "Futuristic" },
        { key: "starship", name: "Starship", category: "Futuristic" },
        { key: "quantum", name: "Quantum", category: "Futuristic" },
        { key: "neon", name: "Neon", category: "Cyberpunk" },
        { key: "netrunner", name: "Netrunner", category: "Cyberpunk" },
        { key: "overdrive", name: "Overdrive", category: "Cyberpunk" },
        { key: "chrome", name: "Chrome", category: "Cyberpunk" },
        { key: "glitch", name: "Glitch", category: "Cyberpunk" }
    ]

    function chimeName(key) {
        if (key === "random") return "Random"
        if (key === "inherit") return "Default"
        for (const c of chimes) if (c.key === key) return c.name
        return key
    }

    /// A concrete chime for a choice ("random" picks one).
    function pickChime(key) {
        if (key === "random" || key === "inherit" || !chimes.some(c => c.key === key))
            return chimes[Math.floor(Math.random() * chimes.length)].key
        return key
    }

    readonly property var viewModes: [
        { key: "mini", name: "Mini", icon: "view-list-text" },
        { key: "compact", name: "Compact", icon: "view-list-details" },
        { key: "regular", name: "Regular", icon: "view-grid" },
        { key: "focus", name: "Focus", icon: "zoom-fit-best" }
    ]

    readonly property var cardScales: [0.82, 1.0, 1.22]

    function animationName(key) {
        if (key === "random") return "Random"
        if (key === "none") return "None"
        if (key === "inherit") return "Default"
        for (const a of animations) if (a.key === key) return a.name
        return key
    }

    function isOwnIcon(name) {
        for (const i of groupIcons) if (i.key === name) return true
        return false
    }

    /// A group icon key → image URL; anything else is a theme icon name.
    function iconSource(name) {
        if (name === "tomato")
            return assetBase + "icons/tomado.png"
        return isOwnIcon(name) ? assetBase + "group-icons/" + name + ".svg" : (name || "chronometer")
    }

    function pad(n) {
        return n < 10 ? "0" + n : "" + n
    }

    /// Whole seconds left, rounded so a slightly early tick still shows the
    /// right second.
    function secondsLeft(ms) {
        return Math.max(0, Math.ceil((ms - 60) / 1000))
    }

    /// 7 → "0:07", 1500 → "25:00", 4000 → "1:06:40"
    function formatSeconds(total) {
        total = Math.max(0, Math.floor(total))
        const h = Math.floor(total / 3600)
        const m = Math.floor((total % 3600) / 60)
        const s = total % 60
        return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s)
    }

    function formatMs(ms) {
        return formatSeconds(secondsLeft(ms))
    }

    /// 1500000 → "25 min", 5400000 → "1 h 30 min", 45000 → "45 s"
    function formatDuration(ms) {
        const total = Math.round(ms / 1000)
        const h = Math.floor(total / 3600)
        const m = Math.floor((total % 3600) / 60)
        const s = total % 60
        const parts = []
        if (h) parts.push(h + " h")
        if (m) parts.push(m + " min")
        if (s || !parts.length) parts.push(s + " s")
        return parts.join(" ")
    }

    function clockTime(epochMs) {
        return Qt.formatTime(new Date(epochMs), Qt.locale().timeFormat(Locale.ShortFormat))
    }

    // -- easing helpers for the start animations ----------------------------
    function clamp01(x) { return x < 0 ? 0 : (x > 1 ? 1 : x) }
    function seg(t, a, b) { return clamp01((t - a) / (b - a)) }
    function lerp(a, b, x) { return a + (b - a) * x }
    function easeOut(x) { x = clamp01(x); return 1 - Math.pow(1 - x, 3) }
    function easeIn(x) { x = clamp01(x); return x * x * x }
    function easeInOut(x) { x = clamp01(x); return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2 }
    function easeOutBack(x) { x = clamp01(x); const c = 1.70158; return 1 + (c + 1) * Math.pow(x - 1, 3) + c * Math.pow(x - 1, 2) }
    function bell(x) { return Math.sin(Math.PI * clamp01(x)) }

    /// A deterministic 0..1 pseudo-random value for (seed, i).
    function hash(seed, i) {
        const x = Math.sin(seed * 12.9898 + i * 78.233) * 43758.5453
        return x - Math.floor(x)
    }
}
