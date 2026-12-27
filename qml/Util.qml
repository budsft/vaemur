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
    /// The choices for how a ring's arc ends, and each one's corner
    /// roundness for the ring shaders (0 flat, 1 round).
    readonly property var ringEnds: [
        { key: "flat", name: "Flat" }, { key: "soft", name: "Soft" },
        { key: "round", name: "Round" }, { key: "fade", name: "Fade" }]
    /// Ring thicknesses: `band` scales the ring itself, `effect` the
    /// animated styles' effects, which shrink only half as much so flames,
    /// glows and ghosts keep room to move.
    readonly property var ringWeights: [
        { key: "thin", name: "Thin", band: 0.55, effect: 0.775 },
        { key: "medium", name: "Medium", band: 0.75, effect: 0.875 },
        { key: "thick", name: "Thick", band: 1, effect: 1 }]
    function ringWeight(key) { return ringWeights.find(w => w.key === key) || ringWeights[1] }
    function capRound(ends) { return ends === "round" ? 1 : (ends === "soft" ? 0.45 : 0) }
    /// The light a ring or shape casts on its card. Keep in step with
    /// RING_LIGHTS in src/model.rs.
    readonly property var ringLights: [
        { key: "off", name: "Off", strength: 0 },
        { key: "soft", name: "Soft", strength: 0.55 },
        { key: "bright", name: "Bright", strength: 1 }]
    function ringLight(key) { return ringLights.find(l => l.key === key) || ringLights[0] }
    /// The light a timer casts: its own choice, else its group template's,
    /// else the global one.
    function resolveLight(own, template, global) {
        return ringLight(own && own !== "inherit" ? own : (template && template !== "inherit" ? template : global)).key
    }
    function progressIsShape(key) { return !!progressInfo(key).shape }
    function progressTextBelow(key) { return !!progressInfo(key).below }

    // Routines to start from: [label, seconds] steps, rounds (0 = until
    // stopped).
    /// "4 steps × 6 · 1:36" for a routine ({steps:[{label,duration_ms}], rounds}).
    function routineSummary(r) {
        if (!r || !r.steps || !r.steps.length)
            return "No steps"
        const one = r.steps.reduce((sum, st) => sum + st.duration_ms, 0)
        const n = r.steps.length + (r.steps.length === 1 ? " step" : " steps")
        return r.rounds === 0 ? n + " · repeats · " + formatShort(one) + " a round"
             : r.rounds > 1 ? n + " × " + r.rounds + " · " + formatShort(one * r.rounds)
             : n + " · " + formatShort(one)
    }

    /// The pause before each of a routine's next steps (ms): its own, or
    /// the one in Settings.
    function stepPause(r) {
        return r && r.pause_ms !== undefined && r.pause_ms !== null ? r.pause_ms : Ui.settings.step_pause_ms
    }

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
        { key: "bokeh", name: "Bokeh", hint: "Soft out-of-focus lights", moves: true },
        { key: "fire", name: "Fire", hint: "Flames that burn down with the time", dark: true, moves: true },
        { key: "forest", name: "Forest", hint: "Misty pines, sunlight and fireflies", dark: true, moves: true },
        { key: "meadow", name: "Meadow", hint: "Tall grass bending in the wind", moves: true }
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

    // Keep in step with DIGIT_STYLES in src/model.rs. `ms` is how long a
    // change takes (at Plasma's normal animation speed).
    readonly property var digitStyles: [
        { key: "none", name: "None", hint: "Digits change at once", ms: 0 },
        { key: "roll", name: "Roll", hint: "Digits roll past like an odometer", ms: 460 },
        { key: "flip", name: "Flip", hint: "Split-flap halves fold down", ms: 480 },
        { key: "fade", name: "Dissolve", hint: "Each digit melts into the next", ms: 420 },
        { key: "drop", name: "Drop", hint: "New digits drop in with a bounce; old ones tip away", ms: 560 },
        { key: "drum", name: "Drum", hint: "Digits printed round a turning drum", ms: 460 },
        { key: "decode", name: "Decode", hint: "Digits flicker through numbers, then lock in", ms: 420 }
    ]

    function digitInfo(key) {
        for (const d of digitStyles) if (d.key === key) return d
        return digitStyles[1]
    }
    function digitName(key) {
        if (key === "random") return "Random"
        if (key === "inherit") return "Default"
        return digitInfo(key).name
    }

    /// The digit style a timer shows: its own choice, else its group
    /// template's, else the global one. Random picks a moving style from
    /// `seed`, so a timer keeps one style per start.
    function resolveDigits(own, template, global, seed) {
        let k = own && own !== "inherit" ? own : (template && template !== "inherit" ? template : global)
        if (k === "random") {
            const n = digitStyles.length - 1
            return digitStyles[1 + ((Math.abs(Math.floor(seed)) % n) + n) % n].key
        }
        return digitStyles.some(d => d.key === k) ? k : "roll"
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

    /// White or near-black, whichever reads better on a fill of `c` (icons
    /// and text on an accent: light ones such as yellow, or "no color" in a
    /// dark theme, take dark ink).
    function ink(c) {
        const lin = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
        const l = 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b)
        return l > 0.42 ? "#1b1e20" : "white"
    }

    /// The accent turned a little around the color wheel, for two-tone effects.
    function shiftHue(c, turn) {
        if (c.hslHue < 0)
            return c
        return Qt.hsla((c.hslHue + turn + 1) % 1, c.hslSaturation, Math.min(0.75, c.hslLightness + 0.06), c.a)
    }

    /// The close button's light: from its outermost trace to its brightest
    /// part, then the hot edge around the × and the × itself. Keep in step
    /// with CLOSE_GLOWS in src/model.rs.
    readonly property var closeGlows: [
        { key: "amber", name: "Amber", rim: "#8c339e", ember: "#ed5c14", body: "#ff9e21", core: "#ffc75c", wire: "#a83305", strokes: "#fff7e6" },
        { key: "red", name: "Red", rim: "#6d28a0", ember: "#c4122f", body: "#f5363d", core: "#ff8f78", wire: "#7d0416", strokes: "#fff1ec" },
        { key: "plum", name: "Plum", rim: "#4c1d95", ember: "#74206f", body: "#a8389e", core: "#d873cb", wire: "#450a47", strokes: "#fdf0fd" },
        { key: "ocean", name: "Ocean", rim: "#4a2fa8", ember: "#1560c8", body: "#2f9df5", core: "#8ad4ff", wire: "#07336e", strokes: "#eef8ff" },
        { key: "jade", name: "Jade", rim: "#1f5f9c", ember: "#0b8a68", body: "#2ccb8c", core: "#9ff2c6", wire: "#04452f", strokes: "#effff6" }
    ]
    function closeGlow(key) { return closeGlows.find(g => g.key === key) || closeGlows[0] }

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

    // What a routine's step can sound like besides the chimes: a breath to
    // follow, or a word in one of the voices. Keep in step with
    // BREATH_SOUNDS, VOICES and SPOKEN_WORDS in src/model.rs. `says` finds
    // the word for a step's name; the first match counts.
    readonly property var breathSounds: [
        { key: "breath-in", name: "Breath in", category: "Breath" },
        { key: "breath-out", name: "Breath out", category: "Breath" },
        { key: "breath-hold", name: "Stillness", category: "Breath" }
    ]
    readonly property var voices: [{ key: "voice", name: "Voice" }, { key: "whisper", name: "Whisper" }]
    readonly property var spokenWords: [
        { key: "inhale", name: "Inhale", says: /\binhale/i },
        { key: "exhale", name: "Exhale", says: /\bexhale/i },
        { key: "hold", name: "Hold", says: /\bhold/i },
        { key: "breathein", name: "Breathe in", says: /\bin\b/i },
        { key: "breatheout", name: "Breathe out", says: /\bout\b/i },
        { key: "relax", name: "Relax", says: /\brelax/i },
        { key: "rest", name: "Rest", says: /\brest\b/i },
        { key: "stretch", name: "Stretch", says: /\bstretch/i },
        { key: "switch", name: "Switch sides", says: /\bswitch|\bother side/i },
        { key: "go", name: "Go", says: /\b(go|work)\b/i },
        { key: "focus", name: "Focus", says: /\bfocus/i },
        { key: "break", name: "Take a break", says: /\bbreak\b/i }
    ]
    /// Everything a step can sound like, by category.
    readonly property var stepSounds: [
        { key: "inherit", name: "The timer's chime", category: "" },
        { key: "none", name: "Silent", category: "" },
        { key: "random", name: "Random chime", category: "" }
    ].concat(breathSounds, ...voices.map(v => spokenWords.map(
        w => ({ key: v.key + "-" + w.key, name: w.name, category: v.name }))), chimes)

    /// "Inhale (Voice)", "Singing bowl", "Silent"...
    function stepSoundName(key) {
        const s = stepSounds.find(s => s.key === key) || stepSounds[0]
        return voices.some(v => v.name === s.category) ? s.name + " (" + s.category + ")" : s.name
    }
    /// The same, short enough for a step's row.
    function stepSoundShort(key) {
        const s = stepSounds.find(s => s.key === key)
        return !s || key === "inherit" ? "Chime" : key === "random" ? "Random" : s.name
    }
    /// The sound in `family` that goes with a step's name, or "inherit" when
    /// it has none: a voice's words ("voice", "whisper"), or "breath".
    function soundForStep(label, family) {
        const word = spokenWords.find(w => w.says.test(label))
        if (!word)
            return "inherit"
        if (family !== "breath")
            return family + "-" + word.key
        return { inhale: "breath-in", breathein: "breath-in", exhale: "breath-out", breatheout: "breath-out", hold: "breath-hold" }[word.key] || "inherit"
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

    // Times of day, as minutes from midnight (0..1439).

    readonly property bool clock12h: /a/i.test(Qt.locale().timeFormat(Locale.ShortFormat))
    /// 1050 → "5:30 PM" or "17:30", as the locale writes it.
    function clockMinute(minute) {
        return clockTime(new Date(2000, 0, 1, Math.floor(minute / 60), minute % 60).getTime())
    }
    /// 17 → "5 PM" or "17".
    function clockHour(hour) {
        const l = Qt.locale()
        return clock12h ? ((hour + 11) % 12 + 1) + " " + (hour < 12 ? l.amText : l.pmText) : pad(hour)
    }
    /// What a template adds: "a 5 min timer", "a timer until 5:30 PM".
    function templateText(tpl) {
        return tpl.routine ? "a routine" : tpl.ends_at >= 0 ? "a timer until " + clockMinute(tpl.ends_at)
             : "a " + formatDuration(tpl.duration_ms) + " timer"
    }
    /// When the clock next shows `minute` after `now` (ms); for display, the
    /// timer itself works its end out in src/localtime.rs.
    function nextClockTime(minute, now) {
        const d = new Date(now)
        d.setHours(Math.floor(minute / 60), minute % 60, 0, 0)
        if (d.getTime() <= now)
            d.setDate(d.getDate() + 1)
        return d.getTime()
    }

    // -- easing helpers for the start animations ----------------------------
    function clamp01(x) { return x < 0 ? 0 : (x > 1 ? 1 : x) }
    function seg(t, a, b) { return clamp01((t - a) / (b - a)) }
    function lerp(a, b, x) { return a + (b - a) * x }
    function easeOut(x) { x = clamp01(x); return 1 - Math.pow(1 - x, 3) }
    function easeIn(x) { x = clamp01(x); return x * x * x }
    function easeInOut(x) { x = clamp01(x); return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2 }
    /// Sets off softly but soon, then a long glide to a stop.
    function easeGlide(x) { const u = 1 - Math.pow(1 - clamp01(x), 1.9); return u * u * (3 - 2 * u) }
    function easeOutBack(x) { x = clamp01(x); const c = 1.70158; return 1 + (c + 1) * Math.pow(x - 1, 3) + c * Math.pow(x - 1, 2) }
    function bell(x) { return Math.sin(Math.PI * clamp01(x)) }

    /// A deterministic 0..1 pseudo-random value for (seed, i).
    function hash(seed, i) {
        const x = Math.sin(seed * 12.9898 + i * 78.233) * 43758.5453
        return x - Math.floor(x)
    }
}
