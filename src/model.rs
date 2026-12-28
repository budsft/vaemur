//! Pure timer state: groups, templates, timers, settings and every state
//! transition. No Qt in here, so all of it is unit tested.

use crate::localtime::{next_time_of_day, DAY_MINUTES};
use serde::{Deserialize, Serialize};

pub const SCHEMA_VERSION: u32 = 1;
pub const MAX_DURATION_MS: i64 = 100 * 3_600_000 - 1000; // 99:59:59

// ---------------------------------------------------------------------------
// Chimes
// ---------------------------------------------------------------------------

/// The chimes in assets (classic is assets/chime.wav, the rest are
/// assets/sounds/<name>.ogg). A chime choice is one of these, "random", or
/// (for templates and timers) "inherit".
pub const CHIMES: [&str; 16] = [
    "classic",
    "softbell",
    "crystal",
    "marimba",
    "bowl",
    "musicbox",
    "windchime",
    "pulse",
    "holo",
    "starship",
    "quantum",
    "neon",
    "netrunner",
    "overdrive",
    "chrome",
    "glitch",
];

fn default_chime() -> String {
    "classic".into()
}

fn inherit() -> String {
    "inherit".into()
}

pub fn valid_chime(choice: &str, allow_inherit: bool) -> bool {
    choice == "random" || (allow_inherit && choice == "inherit") || CHIMES.contains(&choice)
}

/// Sounds made for a routine's steps, on top of the chimes. They play once
/// as a step begins and would make poor alarms, so only steps offer them.
/// A breath to follow, or stillness ...
pub const BREATH_SOUNDS: [&str; 3] = ["breath-in", "breath-out", "breath-hold"];

/// ... or a word said by one of the voices: assets/sounds/<voice>-<word>.ogg,
/// made by scripts/make-voice.py.
pub const VOICES: [&str; 2] = ["voice", "whisper"];
pub const SPOKEN_WORDS: [&str; 12] = [
    "inhale",
    "exhale",
    "hold",
    "breathein",
    "breatheout",
    "relax",
    "rest",
    "stretch",
    "switch",
    "go",
    "focus",
    "break",
];

/// What a routine's step may sound like: "inherit" (the timer's chime),
/// "none", or any chime, "random", breath or spoken word.
pub fn valid_step_sound(choice: &str) -> bool {
    choice == "none"
        || valid_chime(choice, true)
        || BREATH_SOUNDS.contains(&choice)
        || choice
            .split_once('-')
            .is_some_and(|(voice, word)| VOICES.contains(&voice) && SPOKEN_WORDS.contains(&word))
}

// ---------------------------------------------------------------------------
// Progress styles
// ---------------------------------------------------------------------------

/// How a timer shows its progress. Rings: "classic" (the still ring) and
/// animated ring shaders (qml/ProgressFx.qml). Shapes: whole other pictures
/// of the time left (qml/ShapeFx.qml). A style choice is one of these,
/// "random", or (for templates and timers) "inherit".
pub const PROGRESS_STYLES: [&str; 17] = [
    "classic",
    "electric",
    "plasma",
    "flame",
    "neon",
    "aurora",
    "stardust",
    "heartbeat",
    "wave",
    "hourglass",
    "moon",
    "candle",
    "potion",
    "sunset",
    "segments",
    "disc",
    "breath",
];

fn default_progress() -> String {
    "classic".into()
}

pub fn valid_progress(choice: &str, allow_inherit: bool) -> bool {
    choice == "random" || (allow_inherit && choice == "inherit") || PROGRESS_STYLES.contains(&choice)
}

// ---------------------------------------------------------------------------
// Card looks
// ---------------------------------------------------------------------------

/// What a timer's card (or compact row) is filled with. "plain" is the
/// flat card; the rest are shaders (qml/CardFx.qml). A look choice is one of
/// these, "random", or (for templates and timers) "inherit".
pub const CARD_LOOKS: [&str; 12] = [
    "plain",
    "glass",
    "silk",
    "tide",
    "nightsky",
    "synthwave",
    "blueprint",
    "topo",
    "bokeh",
    "fire",
    "forest",
    "meadow",
];

fn default_card() -> String {
    "plain".into()
}

pub fn valid_card(choice: &str, allow_inherit: bool) -> bool {
    choice == "random" || (allow_inherit && choice == "inherit") || CARD_LOOKS.contains(&choice)
}

// ---------------------------------------------------------------------------
// Colors
// ---------------------------------------------------------------------------

/// The accent a group, or a timer of its own, is drawn in: "#rrggbb", or
/// "none" for no color at all (a neutral gray that follows the theme). A
/// timer's may also be "inherit": its group's.
pub const NO_COLOR: &str = "none";

/// The color new groups get when none is given.
pub const DEFAULT_ACCENT: &str = NO_COLOR;

/// What a group's timers (or a timer of its own) wear their color on; the
/// rest is drawn as with no color.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct ColorParts {
    /// The progress ring or shape, with the step or "Done" under the time.
    pub ring: bool,
    /// The start/pause button.
    pub button: bool,
    /// The card look.
    pub card: bool,
}

impl Default for ColorParts {
    fn default() -> Self {
        ColorParts {
            ring: true,
            button: true,
            card: true,
        }
    }
}

pub fn valid_color(choice: &str, allow_inherit: bool) -> bool {
    choice == NO_COLOR
        || (allow_inherit && choice == "inherit")
        || (choice.len() == 7 && choice.starts_with('#') && choice[1..].chars().all(|c| c.is_ascii_hexdigit()))
}

/// The light that marks the window's close button (qml/CloseGlow.qml).
pub const CLOSE_GLOWS: &[&str] = &["amber", "red", "plum", "ocean", "jade"];

pub fn valid_close_glow(tone: &str) -> bool {
    CLOSE_GLOWS.contains(&tone)
}

// ---------------------------------------------------------------------------
// Digit motion
// ---------------------------------------------------------------------------

/// How the time's digits change (qml/TimeText.qml): "none" swaps them at
/// once; the rest animate only the characters that change. A choice is one
/// of these, "random", or (for templates and timers) "inherit".
pub const DIGIT_STYLES: [&str; 7] = ["none", "roll", "flip", "fade", "drop", "drum", "decode"];

fn default_digits() -> String {
    "roll".into()
}

/// How thick the progress rings are.
pub const RING_WEIGHTS: &[&str] = &["thin", "medium", "thick"];

pub fn valid_ring_weight(weight: &str) -> bool {
    RING_WEIGHTS.contains(&weight)
}

/// How strongly a ring or shape lights up the card under it
/// (qml/RingLight.qml). A choice is one of these, or (for templates and
/// timers) "inherit".
pub const RING_LIGHTS: &[&str] = &["off", "soft", "bright"];

pub fn valid_ring_light(choice: &str, allow_inherit: bool) -> bool {
    (allow_inherit && choice == "inherit") || RING_LIGHTS.contains(&choice)
}

/// How a ring's arc ends: cut square, slightly rounded, round, or fading out.
pub const RING_ENDS: &[&str] = &["flat", "soft", "round", "fade"];

pub fn valid_ring_ends(ends: &str) -> bool {
    RING_ENDS.contains(&ends)
}

pub fn valid_digits(choice: &str, allow_inherit: bool) -> bool {
    choice == "random" || (allow_inherit && choice == "inherit") || DIGIT_STYLES.contains(&choice)
}

// ---------------------------------------------------------------------------
// Animations
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AnimKind {
    Ripple,
    Comet,
    Iris,
    Embers,
    Liquid,
    Aurora,
    Orbit,
    Cascade,
    Breath,
    Constellation,
}

impl AnimKind {
    pub const ALL: [AnimKind; 10] = [
        AnimKind::Ripple,
        AnimKind::Comet,
        AnimKind::Iris,
        AnimKind::Embers,
        AnimKind::Liquid,
        AnimKind::Aurora,
        AnimKind::Orbit,
        AnimKind::Cascade,
        AnimKind::Breath,
        AnimKind::Constellation,
    ];

    pub fn name(self) -> &'static str {
        match self {
            AnimKind::Ripple => "ripple",
            AnimKind::Comet => "comet",
            AnimKind::Iris => "iris",
            AnimKind::Embers => "embers",
            AnimKind::Liquid => "liquid",
            AnimKind::Aurora => "aurora",
            AnimKind::Orbit => "orbit",
            AnimKind::Cascade => "cascade",
            AnimKind::Breath => "breath",
            AnimKind::Constellation => "constellation",
        }
    }

    pub fn from_name(s: &str) -> Option<Self> {
        Self::ALL.iter().copied().find(|k| k.name() == s)
    }
}

/// What to play when a timer starts. `Inherit` defers to the next level
/// (timer → group template → global setting).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default, Serialize, Deserialize)]
#[serde(into = "String", from = "String")]
pub enum AnimChoice {
    #[default]
    Inherit,
    Random,
    None,
    Kind(AnimKind),
}

impl AnimChoice {
    pub fn name(self) -> &'static str {
        match self {
            AnimChoice::Inherit => "inherit",
            AnimChoice::Random => "random",
            AnimChoice::None => "none",
            AnimChoice::Kind(k) => k.name(),
        }
    }

    pub fn parse(s: &str) -> Self {
        match s {
            "random" => AnimChoice::Random,
            "none" => AnimChoice::None,
            other => AnimKind::from_name(other)
                .map(AnimChoice::Kind)
                .unwrap_or(AnimChoice::Inherit),
        }
    }
}

impl From<AnimChoice> for String {
    fn from(c: AnimChoice) -> String {
        c.name().to_owned()
    }
}

impl From<String> for AnimChoice {
    fn from(s: String) -> Self {
        AnimChoice::parse(&s)
    }
}

// ---------------------------------------------------------------------------
// Timers, templates, groups, settings
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "state", rename_all = "snake_case")]
pub enum TimerState {
    Idle,
    Running { end_ms: i64 },
    Paused { remaining_ms: i64 },
    Finished { at_ms: i64 },
}

impl TimerState {
    pub fn code(&self) -> i32 {
        match self {
            TimerState::Idle => 0,
            TimerState::Running { .. } => 1,
            TimerState::Paused { .. } => 2,
            TimerState::Finished { .. } => 3,
        }
    }
}

/// One step of a routine, such as "Inhale" for 4 seconds.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Step {
    pub label: String,
    pub duration_ms: i64,
    /// What it sounds like as it begins (see `valid_step_sound`).
    #[serde(default = "inherit", skip_serializing_if = "is_inherit")]
    pub sound: String,
}

fn is_inherit(choice: &str) -> bool {
    choice == "inherit"
}

/// A routine: steps played in order, `rounds` times over (0 = until it is
/// stopped). Breathing, stretching, meditation bells, Pomodoro.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Routine {
    pub steps: Vec<Step>,
    #[serde(default = "one")]
    pub rounds: u32,
    /// A soft cue when a step begins: its own sound, or the chime once.
    #[serde(default = "default_true")]
    pub cue: bool,
    /// The pause before each next step, or None for the one in Settings.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pause_ms: Option<u32>,
}

fn one() -> u32 {
    1
}

/// The longest pause between a routine's steps; a longer break is better
/// off as a step of its own.
pub const MAX_STEP_PAUSE_MS: u32 = 10_000;

/// The pause between steps a new install starts with: time to notice the
/// change, and for the ring to refill, before the next step counts.
pub const DEFAULT_STEP_PAUSE_MS: u32 = 1000;

impl Routine {
    /// How long to pause before each next step: its own choice, or else
    /// the one in Settings.
    pub fn pause_or(&self, default_ms: u32) -> i64 {
        i64::from(self.pause_ms.unwrap_or(default_ms).min(MAX_STEP_PAUSE_MS))
    }

    /// Whether it runs just like `other`: the same steps and rounds, however
    /// they sound and whatever the pause between them.
    pub fn runs_like(&self, other: &Routine) -> bool {
        self.rounds == other.rounds
            && self.steps.len() == other.steps.len()
            && self
                .steps
                .iter()
                .zip(&other.steps)
                .all(|(a, b)| a.label == b.label && a.duration_ms == b.duration_ms)
    }

    /// Cleans a routine from the UI: trimmed labels, known sounds, sane
    /// durations and rounds. None when it has no steps.
    pub fn normalized(mut self) -> Option<Routine> {
        self.steps.retain(|s| s.duration_ms > 0);
        self.steps.truncate(64);
        for s in &mut self.steps {
            s.label = s.label.trim().chars().take(40).collect();
            s.duration_ms = clamp_duration(s.duration_ms);
            if !valid_step_sound(&s.sound) {
                s.sound = inherit();
            }
        }
        self.rounds = self.rounds.min(999);
        self.pause_ms = self.pause_ms.map(|ms| ms.min(MAX_STEP_PAUSE_MS));
        (!self.steps.is_empty()).then_some(self)
    }
}

/// A routine kept under a name in Settings, offered as a preset in the
/// timer and template editors. Stored flat: {name, hint, steps, rounds, cue,
/// pause_ms}.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct SavedRoutine {
    pub name: String,
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub hint: String,
    #[serde(flatten)]
    pub routine: Routine,
}

/// The most routines Settings keeps.
pub const MAX_SAVED_ROUTINES: usize = 50;

/// The routines a new install starts with.
pub fn default_routines() -> Vec<SavedRoutine> {
    let r = |name: &str, hint: &str, rounds: u32, steps: &[(&str, i64)]| SavedRoutine {
        name: name.into(),
        hint: hint.into(),
        routine: Routine {
            steps: steps
                .iter()
                .map(|&(label, secs)| Step {
                    label: label.into(),
                    duration_ms: secs * 1000,
                    // The breathing ones talk you through it.
                    sound: match label {
                        "Inhale" => "voice-inhale",
                        "Hold" => "voice-hold",
                        "Exhale" => "voice-exhale",
                        _ => "inherit",
                    }
                    .into(),
                })
                .collect(),
            rounds,
            cue: true,
            pause_ms: None,
        },
    };
    vec![
        r(
            "Pomodoro",
            "Four focus sessions with short breaks, then a long one",
            1,
            &[
                ("Focus", 1500),
                ("Short break", 300),
                ("Focus", 1500),
                ("Short break", 300),
                ("Focus", 1500),
                ("Short break", 300),
                ("Focus", 1500),
                ("Long break", 900),
            ],
        ),
        r(
            "Box breathing",
            "In, hold, out, hold: four counts each",
            6,
            &[("Inhale", 4), ("Hold", 4), ("Exhale", 4), ("Hold", 4)],
        ),
        r(
            "4-7-8 breathing",
            "A calming breath before sleep",
            4,
            &[("Inhale", 4), ("Hold", 7), ("Exhale", 8)],
        ),
        r(
            "Calm breathing",
            "Slow, even breaths",
            10,
            &[("Inhale", 5), ("Exhale", 5)],
        ),
        r(
            "Meditation",
            "A bell to settle in, and one to come back",
            1,
            &[("Settle", 60), ("Meditate", 600), ("Return", 60)],
        ),
        r(
            "Stretching",
            "Hold each stretch, rest between",
            8,
            &[("Stretch", 30), ("Rest", 10)],
        ),
        r("HIIT", "Hard work, short rest", 8, &[("Work", 40), ("Rest", 20)]),
        r(
            "Eye breaks (20-20-20)",
            "Every 20 minutes, look far away for 20 seconds",
            0,
            &[("Screen time", 1200), ("Look far away", 20)],
        ),
    ]
}

/// Cleans saved routines from the UI: named, sane, at most
/// [`MAX_SAVED_ROUTINES`]; ones with no steps are dropped.
pub fn normalize_routines(list: Vec<SavedRoutine>) -> Vec<SavedRoutine> {
    list.into_iter()
        .filter_map(|s| {
            let name: String = s.name.trim().chars().take(40).collect();
            Some(SavedRoutine {
                name: if name.is_empty() { "Routine".into() } else { name },
                hint: s.hint.trim().chars().take(120).collect(),
                routine: s.routine.normalized()?,
            })
        })
        .take(MAX_SAVED_ROUTINES)
        .collect()
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Timer {
    pub id: u32,
    pub label: String,
    pub duration_ms: i64,
    #[serde(default)]
    pub animation: AnimChoice,
    #[serde(default)]
    pub repeat: bool,
    #[serde(default = "default_true")]
    pub sound: bool,
    /// A chime name, "random" or "inherit" (the group template's).
    #[serde(default = "inherit")]
    pub chime: String,
    /// A progress style, "random" or "inherit" (the group template's).
    #[serde(default = "inherit")]
    pub progress: String,
    /// A card look, "random" or "inherit" (the group template's).
    #[serde(default = "inherit")]
    pub card: String,
    /// A digit style, "random" or "inherit" (the group template's).
    #[serde(default = "inherit")]
    pub digits: String,
    /// A ring light or "inherit" (the group template's).
    #[serde(default = "inherit")]
    pub light: String,
    /// "#rrggbb", "none" or "inherit" (the group's color).
    #[serde(default = "inherit")]
    pub color: String,
    /// What that color shows on, when it isn't what the group chose.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub color_parts: Option<ColorParts>,
    #[serde(flatten)]
    pub state: TimerState,
    /// Steps to play instead of one countdown.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub routine: Option<Routine>,
    /// Counts down to this time of day (a minute, local time) instead of
    /// for `duration_ms`.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub ends_at: Option<u32>,
    /// Where a routine is: its step and round (0-based).
    #[serde(default, skip_serializing_if = "is_zero_usize")]
    pub step: usize,
    #[serde(default, skip_serializing_if = "is_zero_u32")]
    pub round: u32,
    /// The chime a finished timer rings with (Random already picked).
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub ring: String,
    /// How long the current run is: the duration plus any time added to
    /// it, so the ring keeps measuring the whole run. 0 means the duration.
    #[serde(default, skip_serializing_if = "is_zero")]
    pub span_ms: i64,
    /// A finished timer that should not ring: it ran out while Vaemur was
    /// not running at all, so the chime would come hours late.
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub quiet: bool,
    /// Bumped every time the timer starts, so the UI knows to play the start
    /// animation (it reacts to changes only, never to the initial value).
    #[serde(skip)]
    pub start_serial: u32,
    /// The animation resolved at the last start (Random already picked).
    #[serde(skip)]
    pub last_anim: Option<AnimKind>,
}

fn is_zero(v: &i64) -> bool {
    *v == 0
}
fn is_zero_usize(v: &usize) -> bool {
    *v == 0
}
fn is_zero_u32(v: &u32) -> bool {
    *v == 0
}

impl Timer {
    pub fn routine(&self) -> Option<&Routine> {
        self.routine.as_ref().filter(|r| !r.steps.is_empty())
    }

    /// How long the current countdown is: the routine's current step, or
    /// the timer's duration.
    pub fn step_duration(&self) -> i64 {
        match self.routine() {
            Some(r) => r.steps[self.step.min(r.steps.len() - 1)].duration_ms,
            None => self.duration_ms,
        }
    }

    /// The length of the current run (what the ring measures against).
    pub fn span(&self) -> i64 {
        if self.span_ms > 0 {
            self.span_ms
        } else {
            self.step_duration()
        }
    }

    /// The color this timer is drawn in: its own, or else its group's.
    pub fn color_in<'a>(&'a self, group: &'a Group) -> &'a str {
        if self.color == "inherit" {
            &group.accent
        } else {
            &self.color
        }
    }

    /// What its color shows on: its own choice, or else its group's.
    pub fn color_parts_in(&self, group: &Group) -> ColorParts {
        self.color_parts.unwrap_or(group.color_parts)
    }

    /// Milliseconds left at `now` (never negative; Finished is 0). A run
    /// that is yet to count, held for its start animation (`hold_start`) or
    /// in the pause before a routine's step, has its whole span left.
    pub fn remaining_at(&self, now: i64) -> i64 {
        match self.state {
            TimerState::Idle => self.step_duration(),
            TimerState::Running { end_ms } => (end_ms - now).clamp(0, self.span()),
            TimerState::Paused { remaining_ms } => remaining_ms,
            TimerState::Finished { .. } => 0,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Template {
    pub label: String,
    pub duration_ms: i64,
    pub animation: AnimChoice,
    pub repeat: bool,
    pub sound: bool,
    /// A chime name, "random" or "inherit" (the global setting).
    pub chime: String,
    /// A progress style, "random" or "inherit" (the global setting).
    pub progress: String,
    /// A card look, "random" or "inherit" (the global setting).
    pub card: String,
    /// A digit style, "random" or "inherit" (the global setting).
    pub digits: String,
    /// A ring light or "inherit" (the global setting).
    pub light: String,
    /// New timers play these steps instead of one countdown.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub routine: Option<Routine>,
    /// New timers count down to this time of day (see `Timer::ends_at`).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub ends_at: Option<u32>,
    pub auto_start: bool,
}

impl Default for Template {
    fn default() -> Self {
        Template {
            label: String::new(),
            duration_ms: 5 * 60_000,
            animation: AnimChoice::Inherit,
            repeat: false,
            sound: true,
            chime: inherit(),
            progress: inherit(),
            card: inherit(),
            digits: inherit(),
            light: inherit(),
            routine: None,
            ends_at: None,
            auto_start: false,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Group {
    pub id: u32,
    pub name: String,
    pub icon: String,
    pub accent: String,
    /// Where its timers show their color (the group's or their own).
    #[serde(default)]
    pub color_parts: ColorParts,
    #[serde(default)]
    pub template: Template,
    #[serde(default)]
    pub timers: Vec<Timer>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Settings {
    pub animation: AnimChoice,
    /// "mini" | "compact" | "regular" | "focus"
    pub view: String,
    /// 0 = small, 1 = medium, 2 = large
    pub card_size: u8,
    /// The whole interface's size in percent, on top of the display's
    /// scale; 100 is `BASE_INTERFACE_SCALE`. Applied at startup (see
    /// `main.rs`).
    pub interface_size: u32,
    /// Where the group tabs go: "top" or "left".
    pub tabs: String,
    pub show_in_taskbar: bool,
    pub keep_above_mini: bool,
    /// The color of the close button's light: one of `CLOSE_GLOWS`.
    pub close_glow: String,
    /// Draw an × in that light.
    pub close_mark: bool,
    pub smooth_ring: bool,
    /// How thick the progress rings are: one of `RING_WEIGHTS`.
    pub ring_weight: String,
    /// The light rings cast on their cards: one of `RING_LIGHTS`.
    pub ring_light: String,
    /// How the Classic ring's arc ends: one of `RING_ENDS`.
    pub ring_ends: String,
    /// How the animated rings' arcs end: one of `RING_ENDS`.
    pub animated_ring_ends: String,
    pub sound: bool,
    /// A chime name or "random".
    pub chime: String,
    /// A progress style or "random".
    pub progress: String,
    /// A card look or "random". Named `card_look` because `card_size` is
    /// taken by the size setting.
    #[serde(rename = "card_look")]
    pub card: String,
    /// How the time's digits change: a digit style.
    pub digits: String,
    pub notify: bool,
    pub reduce_motion: bool,
    /// Remembered window size for each view mode.
    pub sizes: std::collections::BTreeMap<String, [i32; 2]>,
    /// Routines offered as presets in the editors, edited in Settings.
    pub routines: Vec<SavedRoutine>,
    /// The pause between a routine's steps, for routines without their own.
    pub step_pause_ms: u32,
    /// One-tap durations under the timer editor's dial, in seconds.
    pub durations: Vec<u32>,
}

/// The interface sizes Settings accepts, in percent.
pub const INTERFACE_SIZES: std::ops::RangeInclusive<u32> = 80..=120;

/// Vaemur is designed to be seen a little larger than Qt draws it: its
/// 100% interface size is this scale factor, and the setting shrinks or
/// enlarges the window from there.
pub const BASE_INTERFACE_SCALE: f64 = 1.2;

/// Keeps an interface size in range.
pub fn clamp_interface_size(percent: u32) -> u32 {
    percent.clamp(*INTERFACE_SIZES.start(), *INTERFACE_SIZES.end())
}

/// The most duration presets Settings keeps.
pub const MAX_DURATIONS: usize = 24;

/// The duration presets a new install starts with (seconds).
pub fn default_durations() -> Vec<u32> {
    vec![10, 30, 60, 180, 300, 600, 900, 1500, 2700, 3600]
}

/// Cleans duration presets from the UI: in range, sorted, no repeats.
pub fn normalize_durations(mut list: Vec<u32>) -> Vec<u32> {
    let max = (MAX_DURATION_MS / 1000) as u32;
    list.retain(|&s| s >= 1 && s <= max);
    list.sort_unstable();
    list.dedup();
    list.truncate(MAX_DURATIONS);
    list
}

impl Default for Settings {
    fn default() -> Self {
        Settings {
            animation: AnimChoice::Random,
            view: "regular".into(),
            card_size: 1,
            interface_size: 100,
            tabs: "top".into(),
            show_in_taskbar: true,
            keep_above_mini: true,
            close_glow: "amber".into(),
            close_mark: false,
            smooth_ring: false,
            ring_weight: "medium".into(),
            ring_light: "off".into(),
            ring_ends: "flat".into(),
            animated_ring_ends: "round".into(),
            sound: true,
            chime: default_chime(),
            progress: default_progress(),
            card: default_card(),
            digits: default_digits(),
            notify: true,
            reduce_motion: false,
            sizes: Default::default(),
            routines: default_routines(),
            step_pause_ms: DEFAULT_STEP_PAUSE_MS,
            durations: default_durations(),
        }
    }
}

/// A timer that just finished, reported so the UI can notify.
#[derive(Debug, Clone, PartialEq)]
pub struct Finished {
    pub id: u32,
    pub group: String,
    pub label: String,
    pub sound: bool,
    /// The chime or step sound to play (resolved, never "random" or
    /// "inherit"; empty for a silent step).
    pub chime: String,
    pub repeating: bool,
    /// Repeating at a time of day: the next round is tomorrow's.
    pub daily: bool,
    /// A routine moved on to this step: a cue, not a finish.
    pub step: Option<String>,
    /// Whether that step change wants its cue sound.
    pub cue: bool,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct State {
    pub version: u32,
    pub next_id: u32,
    #[serde(default)]
    pub current_group: usize,
    #[serde(default)]
    pub settings: Settings,
    pub groups: Vec<Group>,
    #[serde(skip, default = "seed")]
    rng: u64,
    #[serde(skip)]
    last_random: Option<AnimKind>,
    #[serde(skip)]
    last_chime: Option<&'static str>,
    /// Cues for the routines that `start` has begun, for the UI to play.
    #[serde(skip)]
    pub openings: Vec<Finished>,
}

fn default_true() -> bool {
    true
}

fn seed() -> u64 {
    let t = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_nanos() as u64)
        .unwrap_or(0x9E37_79B9_7F4A_7C15);
    (t ^ (std::process::id() as u64).rotate_left(32)) | 1
}

impl Default for State {
    fn default() -> Self {
        let mut s = State {
            version: SCHEMA_VERSION,
            next_id: 1,
            current_group: 0,
            settings: Settings::default(),
            groups: Vec::new(),
            rng: seed(),
            last_random: None,
            last_chime: None,
            openings: Vec::new(),
        };
        for (name, icon, minutes) in [
            ("General", "general", 5),
            ("Cooking", "cooking", 10),
            ("Study", "study", 25),
            ("Work", "work", 50),
        ] {
            let g = s.add_group(name, icon, NO_COLOR);
            s.groups[g].template.duration_ms = minutes * 60_000;
        }
        s
    }
}

/// A time of day from the UI (a negative minute means none).
pub fn valid_ends_at(minute: i32) -> Option<u32> {
    u32::try_from(minute).ok().filter(|m| *m < DAY_MINUTES)
}

fn clamp_duration(ms: i64) -> i64 {
    ms.clamp(1000, MAX_DURATION_MS)
}

impl State {
    fn new_id(&mut self) -> u32 {
        let id = self.next_id;
        self.next_id = self.next_id.wrapping_add(1).max(1);
        id
    }

    fn next_rand(&mut self) -> u64 {
        // xorshift64*
        let mut x = self.rng;
        x ^= x >> 12;
        x ^= x << 25;
        x ^= x >> 27;
        self.rng = x;
        x.wrapping_mul(0x2545_F491_4F6C_DD1D)
    }

    /// Fix anything a hand-edited or older file could get wrong.
    pub fn normalize(&mut self) {
        if self.groups.is_empty() {
            let d = State::default();
            self.groups = d.groups;
        }
        let max_id = self
            .groups
            .iter()
            .flat_map(|g| std::iter::once(g.id).chain(g.timers.iter().map(|t| t.id)))
            .max()
            .unwrap_or(0);
        if self.next_id <= max_id {
            self.next_id = max_id + 1;
        }
        if self.current_group >= self.groups.len() {
            self.current_group = 0;
        }
        if self.settings.card_size > 2 {
            self.settings.card_size = 1;
        }
        self.settings.interface_size = clamp_interface_size(self.settings.interface_size);
        self.settings.step_pause_ms = self.settings.step_pause_ms.min(MAX_STEP_PAUSE_MS);
        if !matches!(self.settings.view.as_str(), "mini" | "compact" | "regular" | "focus") {
            self.settings.view = "regular".into();
        }
        if !matches!(self.settings.tabs.as_str(), "top" | "left") {
            self.settings.tabs = "top".into();
        }
        if self.settings.animation == AnimChoice::Inherit {
            self.settings.animation = AnimChoice::Random;
        }
        if !valid_chime(&self.settings.chime, false) {
            self.settings.chime = default_chime();
        }
        if !valid_close_glow(&self.settings.close_glow) {
            self.settings.close_glow = "amber".into();
        }
        if !valid_progress(&self.settings.progress, false) {
            self.settings.progress = default_progress();
        }
        if !valid_card(&self.settings.card, false) {
            self.settings.card = default_card();
        }
        if !valid_ring_weight(&self.settings.ring_weight) {
            self.settings.ring_weight = "medium".into();
        }
        if !valid_ring_light(&self.settings.ring_light, false) {
            self.settings.ring_light = "off".into();
        }
        if !valid_ring_ends(&self.settings.ring_ends) {
            self.settings.ring_ends = "flat".into();
        }
        if !valid_ring_ends(&self.settings.animated_ring_ends) {
            self.settings.animated_ring_ends = "round".into();
        }
        if !valid_digits(&self.settings.digits, false) {
            self.settings.digits = default_digits();
        }
        for g in &mut self.groups {
            if !valid_color(&g.accent, false) {
                g.accent = DEFAULT_ACCENT.into();
            }
            g.template.duration_ms = clamp_duration(g.template.duration_ms);
            g.template.ends_at = g.template.ends_at.filter(|m| *m < DAY_MINUTES);
            if !valid_chime(&g.template.chime, true) {
                g.template.chime = inherit();
            }
            if !valid_progress(&g.template.progress, true) {
                g.template.progress = inherit();
            }
            if !valid_card(&g.template.card, true) {
                g.template.card = inherit();
            }
            if !valid_digits(&g.template.digits, true) {
                g.template.digits = inherit();
            }
            if !valid_ring_light(&g.template.light, true) {
                g.template.light = inherit();
            }
            for t in &mut g.timers {
                if !valid_ring_light(&t.light, true) {
                    t.light = inherit();
                }
                t.duration_ms = clamp_duration(t.duration_ms);
                t.ends_at = t.ends_at.filter(|m| *m < DAY_MINUTES);
                if !valid_chime(&t.chime, true) {
                    t.chime = inherit();
                }
                if !valid_progress(&t.progress, true) {
                    t.progress = inherit();
                }
                if !valid_card(&t.card, true) {
                    t.card = inherit();
                }
                if !valid_digits(&t.digits, true) {
                    t.digits = inherit();
                }
                if !valid_color(&t.color, true) {
                    t.color = inherit();
                }
                if !t.ring.is_empty() && !CHIMES.contains(&t.ring.as_str()) {
                    t.ring = default_chime();
                }
            }
        }
    }

    // -- groups -------------------------------------------------------------

    pub fn add_group(&mut self, name: &str, icon: &str, accent: &str) -> usize {
        let accent = if valid_color(accent, false) {
            accent
        } else {
            DEFAULT_ACCENT
        };
        let id = self.new_id();
        self.groups.push(Group {
            id,
            name: name.to_owned(),
            icon: icon.to_owned(),
            accent: accent.to_owned(),
            color_parts: ColorParts::default(),
            template: Template::default(),
            timers: Vec::new(),
        });
        self.groups.len() - 1
    }

    /// Removes a group; the last remaining group can't be removed.
    pub fn remove_group(&mut self, g: usize) -> bool {
        if g >= self.groups.len() || self.groups.len() <= 1 {
            return false;
        }
        self.groups.remove(g);
        if self.current_group >= self.groups.len() || self.current_group > g {
            self.current_group = self.current_group.saturating_sub(1);
        }
        true
    }

    pub fn move_group(&mut self, from: usize, to: usize) -> bool {
        if from >= self.groups.len() || to >= self.groups.len() || from == to {
            return false;
        }
        let current_id = self.groups.get(self.current_group).map(|g| g.id);
        let g = self.groups.remove(from);
        self.groups.insert(to, g);
        if let Some(id) = current_id {
            self.current_group = self.groups.iter().position(|g| g.id == id).unwrap_or(0);
        }
        true
    }

    // -- timers -------------------------------------------------------------

    fn timer_mut(&mut self, g: usize, t: usize) -> Option<&mut Timer> {
        self.groups.get_mut(g)?.timers.get_mut(t)
    }

    pub fn timer(&self, g: usize, t: usize) -> Option<&Timer> {
        self.groups.get(g)?.timers.get(t)
    }

    /// Adds a timer built from the group's template. Returns its index.
    pub fn add_from_template(&mut self, g: usize, now: i64) -> Option<usize> {
        let tpl = self.groups.get(g)?.template.clone();
        let n = self.groups[g].timers.len() + 1;
        let label = if tpl.label.trim().is_empty() {
            format!("Timer {n}")
        } else if self.groups[g].timers.iter().any(|t| t.label == tpl.label) {
            format!("{} {n}", tpl.label.trim())
        } else {
            tpl.label.trim().to_owned()
        };
        let idx = self.add_timer(g, &label, tpl.duration_ms, tpl.animation, tpl.repeat, tpl.sound)?;
        self.groups[g].timers[idx].chime = tpl.chime;
        self.groups[g].timers[idx].progress = tpl.progress;
        self.groups[g].timers[idx].card = tpl.card;
        self.groups[g].timers[idx].digits = tpl.digits;
        self.groups[g].timers[idx].light = tpl.light;
        self.groups[g].timers[idx].routine = tpl.routine;
        self.groups[g].timers[idx].ends_at = tpl.ends_at;
        if tpl.auto_start {
            self.start(g, idx, now);
        }
        Some(idx)
    }

    pub fn add_timer(
        &mut self,
        g: usize,
        label: &str,
        duration_ms: i64,
        animation: AnimChoice,
        repeat: bool,
        sound: bool,
    ) -> Option<usize> {
        if g >= self.groups.len() {
            return None;
        }
        let id = self.new_id();
        let group = &mut self.groups[g];
        group.timers.push(Timer {
            id,
            label: label.trim().to_owned(),
            duration_ms: clamp_duration(duration_ms),
            animation,
            repeat,
            sound,
            chime: inherit(),
            progress: inherit(),
            card: inherit(),
            digits: inherit(),
            light: inherit(),
            color: inherit(),
            color_parts: None,
            state: TimerState::Idle,
            routine: None,
            ends_at: None,
            step: 0,
            round: 0,
            span_ms: 0,
            ring: String::new(),
            quiet: false,
            start_serial: 0,
            last_anim: None,
        });
        Some(group.timers.len() - 1)
    }

    /// Edits a timer. A changed duration resets an idle timer's display;
    /// a running or paused timer keeps its current countdown.
    pub fn edit_timer(
        &mut self,
        g: usize,
        t: usize,
        label: &str,
        duration_ms: i64,
        animation: AnimChoice,
        repeat: bool,
        sound: bool,
    ) -> bool {
        let Some(timer) = self.timer_mut(g, t) else {
            return false;
        };
        timer.label = label.trim().to_owned();
        timer.duration_ms = clamp_duration(duration_ms);
        timer.animation = animation;
        timer.repeat = repeat;
        timer.sound = sound;
        true
    }

    pub fn remove_timer(&mut self, g: usize, t: usize) -> bool {
        match self.groups.get_mut(g) {
            Some(group) if t < group.timers.len() => {
                group.timers.remove(t);
                true
            }
            _ => false,
        }
    }

    /// Moves a timer to another place in its group.
    pub fn move_timer(&mut self, g: usize, from: usize, to: usize) -> bool {
        let Some(group) = self.groups.get_mut(g) else {
            return false;
        };
        if from >= group.timers.len() || to >= group.timers.len() || from == to {
            return false;
        }
        let timer = group.timers.remove(from);
        group.timers.insert(to, timer);
        true
    }

    /// Moves a timer to the end of another group, keeping its state.
    /// Returns its index there.
    pub fn move_timer_to_group(&mut self, g: usize, t: usize, target: usize) -> Option<usize> {
        if g == target || target >= self.groups.len() || self.timer(g, t).is_none() {
            return None;
        }
        let timer = self.groups[g].timers.remove(t);
        self.groups[target].timers.push(timer);
        Some(self.groups[target].timers.len() - 1)
    }

    /// Makes a timer a routine (or a plain timer again with None). A
    /// running or paused one starts over, unless its steps and rounds stay
    /// the same (only its sounds or the pause changed).
    pub fn set_timer_routine(&mut self, g: usize, t: usize, routine: Option<Routine>) -> bool {
        let Some(timer) = self.timer_mut(g, t) else {
            return false;
        };
        let routine = routine.and_then(Routine::normalized);
        if timer.routine == routine {
            return false;
        }
        if let (Some(old), Some(new)) = (&timer.routine, &routine) {
            if old.runs_like(new) {
                timer.routine = routine;
                return true;
            }
        }
        if routine.is_some() {
            timer.ends_at = None;
        }
        timer.routine = routine;
        timer.step = 0;
        timer.round = 0;
        timer.span_ms = 0;
        if !matches!(timer.state, TimerState::Idle) {
            timer.state = TimerState::Idle;
        }
        true
    }

    /// Makes a timer count down to a time of day (or for its duration again
    /// with None). A running one is aimed at its new time, or stops when it
    /// changes kind.
    pub fn set_timer_ends_at(&mut self, g: usize, t: usize, ends_at: Option<u32>, now: i64) -> bool {
        let Some(timer) = self.timer_mut(g, t) else {
            return false;
        };
        let ends_at = ends_at.filter(|m| *m < DAY_MINUTES);
        if timer.ends_at == ends_at {
            return false;
        }
        match (timer.state, timer.ends_at, ends_at) {
            (TimerState::Running { end_ms }, Some(_), Some(minute)) => {
                // The run keeps the part it has behind it.
                let elapsed = (timer.span() - (end_ms - now)).max(0);
                let end_ms = next_time_of_day(minute, now);
                timer.span_ms = elapsed + end_ms - now;
                timer.state = TimerState::Running { end_ms };
            }
            (TimerState::Finished { .. }, _, _) => {}
            _ => {
                timer.state = TimerState::Idle;
                timer.span_ms = 0;
            }
        }
        if ends_at.is_some() {
            timer.routine = None;
            timer.step = 0;
            timer.round = 0;
        }
        timer.ends_at = ends_at;
        true
    }

    /// Jumps a running or paused routine to its next step (finishing it
    /// after the last one). Returns what happened, as process_due would.
    pub fn skip_step(&mut self, g: usize, t: usize, now: i64) -> Option<Finished> {
        let timer = self.timer_mut(g, t)?;
        timer.routine()?;
        match timer.state {
            TimerState::Running { .. } => timer.state = TimerState::Running { end_ms: now },
            TimerState::Paused { .. } => {
                // Step on, staying paused.
                timer.state = TimerState::Running { end_ms: now };
                let (_, mut finished) = self.process_due_one(g, t, now);
                let timer = self.timer_mut(g, t)?;
                if let TimerState::Running { .. } = timer.state {
                    timer.state = TimerState::Paused {
                        remaining_ms: timer.remaining_at(now),
                    };
                }
                return finished.pop();
            }
            _ => return None,
        }
        let (_, mut finished) = self.process_due_one(g, t, now);
        finished.pop()
    }

    fn process_due_one(&mut self, g: usize, t: usize, now: i64) -> (Vec<(usize, usize)>, Vec<Finished>) {
        self.process_due_where(now, Some((g, t)))
    }

    /// Sets a timer's chime choice (a name, "random" or "inherit").
    pub fn set_timer_chime(&mut self, g: usize, t: usize, chime: &str) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) if valid_chime(chime, true) => {
                timer.chime = chime.to_owned();
                true
            }
            _ => false,
        }
    }

    /// Sets a timer's progress style (a style, "random" or "inherit").
    pub fn set_timer_progress(&mut self, g: usize, t: usize, style: &str) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) if valid_progress(style, true) => {
                timer.progress = style.to_owned();
                true
            }
            _ => false,
        }
    }

    /// Sets a timer's card look (a look, "random" or "inherit").
    pub fn set_timer_card(&mut self, g: usize, t: usize, look: &str) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) if valid_card(look, true) => {
                timer.card = look.to_owned();
                true
            }
            _ => false,
        }
    }

    /// Sets a timer's digit style (a style, "random" or "inherit").
    pub fn set_timer_digits(&mut self, g: usize, t: usize, style: &str) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) if valid_digits(style, true) => {
                timer.digits = style.to_owned();
                true
            }
            _ => false,
        }
    }

    /// Sets the light a timer's ring casts (a ring light or "inherit").
    pub fn set_timer_light(&mut self, g: usize, t: usize, light: &str) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) if valid_ring_light(light, true) => {
                timer.light = light.to_owned();
                true
            }
            _ => false,
        }
    }

    /// Sets a timer's color ("#rrggbb", "none" or "inherit").
    pub fn set_timer_color(&mut self, g: usize, t: usize, color: &str) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) if valid_color(color, true) => {
                timer.color = color.to_ascii_lowercase();
                true
            }
            _ => false,
        }
    }

    /// Sets what a timer's color shows on, or None for its group's choice.
    pub fn set_timer_color_parts(&mut self, g: usize, t: usize, parts: Option<ColorParts>) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) => {
                timer.color_parts = parts;
                true
            }
            None => false,
        }
    }

    /// Which chime a timer plays, after resolving Inherit and Random.
    pub fn resolve_chime(&mut self, g: usize, t: usize) -> String {
        let mut choice = self.timer(g, t).map(|t| t.chime.clone()).unwrap_or_default();
        if choice == "inherit" {
            choice = self.groups[g].template.chime.clone();
        }
        if choice == "inherit" {
            choice = self.settings.chime.clone();
        }
        if let Some(name) = CHIMES.iter().find(|c| **c == choice) {
            return (*name).to_owned();
        }
        // Random (or anything unknown).
        self.random_chime()
    }

    fn random_chime(&mut self) -> String {
        let pool: Vec<&'static str> = CHIMES.iter().copied().filter(|c| Some(*c) != self.last_chime).collect();
        let name = pool[(self.next_rand() % pool.len() as u64) as usize];
        self.last_chime = Some(name);
        name.to_owned()
    }

    /// What the step a routine is at sounds like, or None when it is silent.
    fn resolve_step_sound(&mut self, g: usize, t: usize) -> Option<String> {
        let timer = self.timer(g, t)?;
        let sound = timer.routine()?.steps.get(timer.step)?.sound.clone();
        match sound.as_str() {
            "none" => None,
            "random" => Some(self.random_chime()),
            // A file edited by hand may name anything.
            s if s == "inherit" || !valid_step_sound(s) => Some(self.resolve_chime(g, t)),
            _ => Some(sound),
        }
    }

    /// The cue as a routine starts: its first step's sound, when it has one
    /// of its own. The chime only marks the changes between steps.
    fn opening_cue(&mut self, g: usize, t: usize) -> Option<Finished> {
        let group = &self.groups[g];
        let timer = &group.timers[t];
        let routine = timer.routine()?;
        if !routine.cue || is_inherit(&routine.steps[0].sound) {
            return None;
        }
        let mut cue = Finished {
            id: timer.id,
            group: group.name.clone(),
            label: timer.label.clone(),
            sound: timer.sound,
            chime: String::new(),
            repeating: false,
            daily: false,
            step: Some(routine.steps[0].label.clone()),
            cue: true,
        };
        cue.chime = self.resolve_step_sound(g, t)?;
        Some(cue)
    }

    /// Which animation a timer should play, after resolving Inherit and Random.
    pub fn resolve_anim(&mut self, g: usize, t: usize) -> Option<AnimKind> {
        if self.settings.reduce_motion {
            return None;
        }
        let timer = self.timer(g, t)?;
        let mut choice = timer.animation;
        if choice == AnimChoice::Inherit {
            choice = self.groups[g].template.animation;
        }
        if choice == AnimChoice::Inherit {
            choice = self.settings.animation;
        }
        match choice {
            AnimChoice::None => None,
            AnimChoice::Kind(k) => Some(k),
            AnimChoice::Random | AnimChoice::Inherit => {
                let pool: Vec<AnimKind> = AnimKind::ALL
                    .iter()
                    .copied()
                    .filter(|k| Some(*k) != self.last_random)
                    .collect();
                let k = pool[(self.next_rand() % pool.len() as u64) as usize];
                self.last_random = Some(k);
                Some(k)
            }
        }
    }

    /// Starts or resumes. Returns true if the timer changed.
    pub fn start(&mut self, g: usize, t: usize, now: i64) -> bool {
        let Some(timer) = self.timer(g, t) else {
            return false;
        };
        if matches!(timer.state, TimerState::Running { .. }) {
            return false;
        }
        let fresh = !matches!(timer.state, TimerState::Paused { .. });
        let anim = if fresh { self.resolve_anim(g, t) } else { None };
        let timer = self.timer_mut(g, t).expect("checked above");
        if fresh {
            // A routine starts over from its first step.
            timer.step = 0;
            timer.round = 0;
        }
        let end_ms = match timer.state {
            TimerState::Paused { remaining_ms } => now + remaining_ms.max(0),
            _ => now + timer.step_duration(),
        };
        timer.state = TimerState::Running { end_ms };
        if fresh {
            timer.span_ms = 0;
            timer.last_anim = anim;
            timer.start_serial = timer.start_serial.wrapping_add(1);
            if let Some(minute) = timer.ends_at {
                let end_ms = next_time_of_day(minute, now);
                timer.state = TimerState::Running { end_ms };
                timer.span_ms = end_ms - now;
            }
            if let Some(cue) = self.opening_cue(g, t) {
                self.openings.push(cue);
            }
        }
        true
    }

    /// Holds a run that has just started for its start animation (`ms`, at
    /// most 3 s): it counts from when the animation ends, so the ring and
    /// the time start full rather than part-way down. Once per start: a run
    /// with more than its span left is already held. Never for a timer that
    /// ends at a time of day: that time doesn't wait.
    pub fn hold_start(&mut self, g: usize, t: usize, ms: i64, now: i64) -> bool {
        let Some(timer) = self.timer_mut(g, t) else {
            return false;
        };
        let TimerState::Running { end_ms } = timer.state else {
            return false;
        };
        let span = timer.span();
        // Only right after a start, and only once.
        if timer.ends_at.is_some() || !(1..=3000).contains(&ms) || end_ms - now > span || span - (end_ms - now) > 1500 {
            return false;
        }
        timer.state = TimerState::Running { end_ms: end_ms + ms };
        true
    }

    /// Pauses a running timer. One that ends at a time of day has nothing to
    /// hold on to, so it stops; started again, it aims for the same time.
    pub fn pause(&mut self, g: usize, t: usize, now: i64) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) => match timer.state {
                TimerState::Running { .. } if timer.ends_at.is_some() => {
                    timer.state = TimerState::Idle;
                    timer.span_ms = 0;
                    true
                }
                TimerState::Running { end_ms } => {
                    let span = timer.span();
                    timer.state = TimerState::Paused {
                        remaining_ms: (end_ms - now).clamp(0, span),
                    };
                    true
                }
                _ => false,
            },
            None => false,
        }
    }

    pub fn toggle(&mut self, g: usize, t: usize, now: i64) -> bool {
        match self.timer(g, t).map(|t| t.state) {
            Some(TimerState::Running { .. }) => self.pause(g, t, now),
            Some(_) => self.start(g, t, now),
            None => false,
        }
    }

    pub fn reset(&mut self, g: usize, t: usize) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) if timer.state != TimerState::Idle => {
                timer.state = TimerState::Idle;
                timer.span_ms = 0;
                timer.step = 0;
                timer.round = 0;
                true
            }
            _ => false,
        }
    }

    /// Adds time: extends a running or paused countdown, lengthens an idle
    /// timer (or moves its time of day), and snoozes a finished one.
    pub fn add_time(&mut self, g: usize, t: usize, ms: i64, now: i64) -> bool {
        let Some(timer) = self.timer_mut(g, t) else {
            return false;
        };
        timer.state = match timer.state {
            TimerState::Idle => {
                match timer.ends_at {
                    Some(minute) => {
                        let moved = i64::from(minute) + ms / 60_000;
                        timer.ends_at = Some(moved.rem_euclid(i64::from(DAY_MINUTES)) as u32);
                    }
                    None => timer.duration_ms = clamp_duration(timer.duration_ms + ms),
                }
                TimerState::Idle
            }
            TimerState::Running { end_ms } => {
                // Yet to count (see `remaining_at`): that wait isn't part
                // of the run.
                let held = (end_ms - now - timer.span()).max(0);
                let end_ms = (end_ms + ms).max(now);
                // The run grows by what was added (never below what is left).
                timer.span_ms = (timer.span() + ms).max(end_ms - now - held).max(1000);
                TimerState::Running { end_ms }
            }
            TimerState::Paused { remaining_ms } => {
                let remaining_ms = (remaining_ms + ms).max(0);
                timer.span_ms = (timer.span() + ms).max(remaining_ms).max(1000);
                TimerState::Paused { remaining_ms }
            }
            TimerState::Finished { .. } => {
                // A snooze is a short run of its own.
                timer.span_ms = ms.max(1000);
                TimerState::Running {
                    end_ms: now + ms.max(1000),
                }
            }
        };
        true
    }

    pub fn dismiss(&mut self, g: usize, t: usize) -> bool {
        match self.timer_mut(g, t) {
            Some(timer) if matches!(timer.state, TimerState::Finished { .. }) => {
                timer.state = TimerState::Idle;
                // A routine goes back to its first step.
                timer.step = 0;
                timer.round = 0;
                timer.span_ms = 0;
                true
            }
            _ => false,
        }
    }

    // -- time ---------------------------------------------------------------

    /// Finishes every running timer that is due at `now`. Repeating timers
    /// roll over to their next cycle. Returns (group, timer) indices that
    /// changed plus what to notify about.
    pub fn process_due(&mut self, now: i64) -> (Vec<(usize, usize)>, Vec<Finished>) {
        self.process_due_where(now, None)
    }

    /// process_due, for every timer or only the one given.
    fn process_due_where(&mut self, now: i64, only: Option<(usize, usize)>) -> (Vec<(usize, usize)>, Vec<Finished>) {
        let default_pause = self.settings.step_pause_ms;
        let mut changed = Vec::new();
        let mut finished = Vec::new();
        for (gi, group) in self.groups.iter_mut().enumerate() {
            for (ti, timer) in group.timers.iter_mut().enumerate() {
                if only.is_some_and(|o| o != (gi, ti)) {
                    continue;
                }
                let TimerState::Running { end_ms } = timer.state else {
                    continue;
                };
                if end_ms > now {
                    continue;
                }
                if let Some(r) = timer.routine().cloned() {
                    // Move on through the steps that are due, each after a
                    // pause; stop after the last step of the last round.
                    let pause = r.pause_or(default_pause);
                    let (mut step, mut round, mut end) = (timer.step, timer.round, end_ms);
                    let mut done = false;
                    for _ in 0..100_000 {
                        step += 1;
                        if step >= r.steps.len() {
                            step = 0;
                            round += 1;
                            if r.rounds != 0 && round >= r.rounds {
                                done = true;
                                break;
                            }
                        }
                        end += pause + r.steps[step].duration_ms.max(1000);
                        if end > now {
                            break;
                        }
                    }
                    timer.span_ms = 0;
                    if done {
                        timer.state = TimerState::Finished { at_ms: end };
                        timer.step = r.steps.len() - 1;
                        timer.round = r.rounds.max(1) - 1;
                        timer.quiet = false;
                    } else {
                        timer.state = TimerState::Running { end_ms: end };
                        timer.step = step;
                        timer.round = round;
                    }
                    changed.push((gi, ti));
                    finished.push(Finished {
                        id: timer.id,
                        group: group.name.clone(),
                        label: timer.label.clone(),
                        sound: timer.sound,
                        chime: String::new(),
                        repeating: false,
                        daily: false,
                        step: (!done).then(|| r.steps[step].label.clone()),
                        cue: r.cue,
                    });
                    continue;
                }
                if let (true, Some(minute)) = (timer.repeat, timer.ends_at) {
                    let end_ms = next_time_of_day(minute, now);
                    timer.state = TimerState::Running { end_ms };
                    timer.span_ms = end_ms - now;
                } else if timer.repeat && timer.duration_ms > 0 {
                    let behind = now - end_ms;
                    let cycles = behind / timer.duration_ms + 1;
                    timer.state = TimerState::Running {
                        end_ms: end_ms + cycles * timer.duration_ms,
                    };
                    timer.span_ms = 0;
                } else {
                    timer.state = TimerState::Finished { at_ms: end_ms };
                    timer.quiet = false;
                }
                changed.push((gi, ti));
                finished.push(Finished {
                    id: timer.id,
                    group: group.name.clone(),
                    label: timer.label.clone(),
                    sound: timer.sound,
                    chime: String::new(),
                    repeating: timer.repeat,
                    daily: timer.repeat && timer.ends_at.is_some(),
                    step: None,
                    cue: false,
                });
            }
        }
        for (f, &(g, t)) in finished.iter_mut().zip(&changed) {
            if f.step.is_some() {
                match self.resolve_step_sound(g, t) {
                    Some(sound) => f.chime = sound,
                    None => f.cue = false,
                }
                continue;
            }
            f.chime = self.resolve_chime(g, t);
            if !f.repeating {
                self.groups[g].timers[t].ring = f.chime.clone();
            }
        }
        (changed, finished)
    }

    /// The earliest end time of any running timer.
    pub fn next_due(&self) -> Option<i64> {
        self.groups
            .iter()
            .flat_map(|g| &g.timers)
            .filter_map(|t| match t.state {
                TimerState::Running { end_ms } => Some(end_ms),
                _ => None,
            })
            .min()
    }

    /// Finished timers whose chime keeps ringing until they are dismissed.
    pub fn ringing_count(&self) -> usize {
        if !self.settings.sound {
            return 0;
        }
        self.groups
            .iter()
            .flat_map(|g| &g.timers)
            .filter(|t| t.sound && !t.quiet && matches!(t.state, TimerState::Finished { .. }))
            .count()
    }

    /// Ids of the finished timers, comma-separated: those whose
    /// notification may still be up.
    pub fn finished_ids(&self) -> String {
        self.groups
            .iter()
            .flat_map(|g| &g.timers)
            .filter(|t| matches!(t.state, TimerState::Finished { .. }))
            .map(|t| t.id.to_string())
            .collect::<Vec<_>>()
            .join(",")
    }

    /// Finds a timer by id: (group, timer).
    pub fn find(&self, id: u32) -> Option<(usize, usize)> {
        self.groups
            .iter()
            .enumerate()
            .find_map(|(g, group)| group.timers.iter().position(|t| t.id == id).map(|t| (g, t)))
    }

    /// Dismisses every finished timer; returns the ones that changed.
    pub fn dismiss_all(&mut self) -> Vec<(usize, usize)> {
        let mut changed = Vec::new();
        for g in 0..self.groups.len() {
            for t in 0..self.groups[g].timers.len() {
                if self.dismiss(g, t) {
                    changed.push((g, t));
                }
            }
        }
        changed
    }

    /// The chime to ring with: the most recently finished ringing timer's.
    /// Empty when nothing rings.
    pub fn ringing_chime(&self) -> String {
        if !self.settings.sound {
            return String::new();
        }
        self.groups
            .iter()
            .flat_map(|g| &g.timers)
            .filter(|t| t.sound && !t.quiet)
            .filter_map(|t| match t.state {
                TimerState::Finished { at_ms } => Some((at_ms, t)),
                _ => None,
            })
            .max_by_key(|(at, _)| *at)
            .map(|(_, t)| {
                if t.ring.is_empty() {
                    default_chime()
                } else {
                    t.ring.clone()
                }
            })
            .unwrap_or_default()
    }

    pub fn count_state(&self, code: i32) -> usize {
        self.groups
            .iter()
            .flat_map(|g| &g.timers)
            .filter(|t| t.state.code() == code)
            .count()
    }

    /// The timer to feature in the mini view and tray tooltip: the soonest
    /// running one, else a finished one, else a paused one.
    pub fn featured(&self) -> Option<(usize, usize)> {
        let mut best: Option<((i32, i64), (usize, usize))> = None;
        for (gi, g) in self.groups.iter().enumerate() {
            for (ti, t) in g.timers.iter().enumerate() {
                let key = match t.state {
                    TimerState::Running { end_ms } => (0, end_ms),
                    TimerState::Finished { at_ms } => (1, -at_ms),
                    TimerState::Paused { remaining_ms } => (2, remaining_ms),
                    TimerState::Idle => continue,
                };
                if best.is_none_or(|(k, _)| key < k) {
                    best = Some((key, (gi, ti)));
                }
            }
        }
        best.map(|(_, idx)| idx)
    }
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

#[cfg(test)]
mod tests {
    use super::*;

    fn state() -> State {
        State {
            rng: 42,
            ..Default::default()
        }
    }

    #[test]
    fn defaults_have_four_groups_with_templates() {
        let s = state();
        assert_eq!(s.groups.len(), 4);
        assert_eq!(s.groups[2].name, "Study");
        assert_eq!(s.groups[2].template.duration_ms, 25 * 60_000);
    }

    #[test]
    fn hold_start_delays_a_fresh_run_once() {
        let mut s = state();
        let t = s.add_timer(0, "Box", 4000, AnimChoice::Random, false, true).unwrap();
        assert!(!s.hold_start(0, t, 1400, 1000), "idle");
        assert!(s.start(0, t, 1000));
        assert!(s.hold_start(0, t, 1400, 1050));
        assert_eq!(s.groups[0].timers[t].state, TimerState::Running { end_ms: 6400 });
        assert!(!s.hold_start(0, t, 1400, 1100), "only once");
        // The whole step is left during the hold, and after a pause too.
        assert_eq!(s.groups[0].timers[t].remaining_at(1500), 4000);
        assert!(s.pause(0, t, 1500));
        assert_eq!(s.groups[0].timers[t].remaining_at(1500), 4000);
        // Not long after a start, nor for more than 3 s.
        assert!(s.start(0, t, 2000));
        assert!(!s.hold_start(0, t, 1400, 4000), "half-way through");
        let u = s.add_timer(0, "Tea", 60_000, AnimChoice::Random, false, true).unwrap();
        assert!(s.start(0, u, 0));
        assert!(!s.hold_start(0, u, 5000, 10));
    }

    #[test]
    fn ring_weight_defaults_to_medium_and_unknown_ones_are_reset() {
        let mut s = state();
        assert_eq!(s.settings.ring_weight, "medium");
        s.settings.ring_weight = "thick".into();
        s.normalize();
        assert_eq!(s.settings.ring_weight, "thick");
        s.settings.ring_weight = "heavy".into();
        s.normalize();
        assert_eq!(s.settings.ring_weight, "medium");
    }

    #[test]
    fn ring_ends_default_to_flat_and_unknown_ones_are_reset() {
        let mut s = state();
        assert_eq!(s.settings.ring_ends, "flat");
        s.settings.ring_ends = "round".into();
        s.normalize();
        assert_eq!(s.settings.ring_ends, "round");
        s.settings.ring_ends = "pointy".into();
        s.normalize();
        assert_eq!(s.settings.ring_ends, "flat");
        assert_eq!(s.settings.animated_ring_ends, "round");
        s.settings.animated_ring_ends = "fade".into();
        s.normalize();
        assert_eq!(s.settings.animated_ring_ends, "fade");
    }

    #[test]
    fn add_from_template_uses_template_and_numbers_labels() {
        let mut s = state();
        s.groups[1].template.label = "Pasta".into();
        s.groups[1].template.duration_ms = 9 * 60_000;
        let a = s.add_from_template(1, 0).unwrap();
        let b = s.add_from_template(1, 0).unwrap();
        assert_eq!(s.groups[1].timers[a].label, "Pasta");
        assert_eq!(s.groups[1].timers[b].label, "Pasta 2");
        assert_eq!(s.groups[1].timers[b].duration_ms, 9 * 60_000);
        assert_eq!(s.groups[1].timers[a].state, TimerState::Idle);
    }

    #[test]
    fn template_auto_start_starts_the_timer() {
        let mut s = state();
        s.groups[0].template.auto_start = true;
        let t = s.add_from_template(0, 1000).unwrap();
        assert_eq!(
            s.groups[0].timers[t].state,
            TimerState::Running {
                end_ms: 1000 + 5 * 60_000
            }
        );
        assert_eq!(s.groups[0].timers[t].start_serial, 1);
    }

    #[test]
    fn start_pause_resume_reset() {
        let mut s = state();
        let t = s.add_timer(0, "x", 60_000, AnimChoice::None, false, true).unwrap();
        assert!(s.start(0, t, 0));
        assert!(!s.start(0, t, 10), "already running");
        assert!(s.pause(0, t, 20_000));
        assert_eq!(s.groups[0].timers[t].state, TimerState::Paused { remaining_ms: 40_000 });
        assert!(s.start(0, t, 100_000));
        assert_eq!(s.groups[0].timers[t].state, TimerState::Running { end_ms: 140_000 });
        assert_eq!(s.groups[0].timers[t].start_serial, 1, "resume doesn't replay animation");
        assert!(s.reset(0, t));
        assert_eq!(s.groups[0].timers[t].remaining_at(0), 60_000);
    }

    #[test]
    fn process_due_finishes_and_repeats() {
        let mut s = state();
        let a = s.add_timer(0, "once", 1_000, AnimChoice::None, false, true).unwrap();
        let b = s.add_timer(0, "loop", 1_000, AnimChoice::None, true, false).unwrap();
        s.start(0, a, 0);
        s.start(0, b, 0);
        assert_eq!(s.next_due(), Some(1_000));
        let (changed, fin) = s.process_due(999);
        assert!(changed.is_empty() && fin.is_empty());
        let (changed, fin) = s.process_due(3_500);
        assert_eq!(changed.len(), 2);
        assert_eq!(fin[0].label, "once");
        assert!(fin[1].repeating && !fin[1].sound);
        assert_eq!(s.groups[0].timers[a].state, TimerState::Finished { at_ms: 1_000 });
        // Missed cycles are skipped: next end is the first one after now.
        assert_eq!(s.groups[0].timers[b].state, TimerState::Running { end_ms: 4_000 });
        assert_eq!(s.next_due(), Some(4_000));
    }

    #[test]
    fn add_time_in_every_state() {
        let mut s = state();
        let t = s.add_timer(0, "x", 60_000, AnimChoice::None, false, true).unwrap();
        s.add_time(0, t, 60_000, 0);
        assert_eq!(s.groups[0].timers[t].duration_ms, 120_000);
        s.start(0, t, 0);
        s.add_time(0, t, 60_000, 0);
        assert_eq!(s.groups[0].timers[t].state, TimerState::Running { end_ms: 180_000 });
        s.process_due(200_000);
        s.add_time(0, t, 60_000, 200_000);
        assert_eq!(s.groups[0].timers[t].state, TimerState::Running { end_ms: 260_000 });
    }

    #[test]
    fn anim_resolution_order() {
        let mut s = state();
        s.settings.animation = AnimChoice::Kind(AnimKind::Iris);
        let t = s.add_timer(0, "x", 1000, AnimChoice::Inherit, false, true).unwrap();
        assert_eq!(s.resolve_anim(0, t), Some(AnimKind::Iris));
        s.groups[0].template.animation = AnimChoice::Kind(AnimKind::Comet);
        assert_eq!(s.resolve_anim(0, t), Some(AnimKind::Comet));
        s.groups[0].timers[t].animation = AnimChoice::None;
        assert_eq!(s.resolve_anim(0, t), None);
        s.groups[0].timers[t].animation = AnimChoice::Kind(AnimKind::Breath);
        s.settings.reduce_motion = true;
        assert_eq!(s.resolve_anim(0, t), None);
    }

    #[test]
    fn random_never_repeats_back_to_back_and_covers_all() {
        let mut s = state();
        let t = s.add_timer(0, "x", 1000, AnimChoice::Random, false, true).unwrap();
        let mut seen = std::collections::HashSet::new();
        let mut prev = None;
        for _ in 0..500 {
            let k = s.resolve_anim(0, t).unwrap();
            assert_ne!(Some(k), prev);
            prev = Some(k);
            seen.insert(k.name());
        }
        assert_eq!(seen.len(), AnimKind::ALL.len());
    }

    #[test]
    fn remove_group_keeps_current_valid_and_last_group() {
        let mut s = state();
        s.current_group = 3;
        assert!(s.remove_group(3));
        assert_eq!(s.current_group, 2);
        assert!(s.remove_group(0));
        assert_eq!(s.current_group, 1);
        assert!(s.remove_group(0));
        assert!(!s.remove_group(0), "last group stays");
    }

    #[test]
    fn featured_prefers_soonest_running() {
        let mut s = state();
        let a = s.add_timer(1, "a", 60_000, AnimChoice::None, false, true).unwrap();
        let b = s.add_timer(2, "b", 30_000, AnimChoice::None, false, true).unwrap();
        assert_eq!(s.featured(), None);
        s.start(1, a, 0);
        s.start(2, b, 0);
        assert_eq!(s.featured(), Some((2, b)));
    }

    #[test]
    fn serde_round_trip_and_normalize() {
        let mut s = state();
        let t = s
            .add_timer(0, "x", 60_000, AnimChoice::Kind(AnimKind::Aurora), true, true)
            .unwrap();
        s.start(0, t, 5);
        let json = serde_json::to_string(&s).unwrap();
        assert!(json.contains("\"aurora\"") && json.contains("\"running\""));
        let mut back: State = serde_json::from_str(&json).unwrap();
        back.normalize();
        assert_eq!(back.groups[0].timers[t].state, TimerState::Running { end_ms: 60_005 });
        assert_eq!(back.groups[0].timers[t].animation, AnimChoice::Kind(AnimKind::Aurora));
        assert_eq!(back.next_id, s.next_id);

        let mut broken: State =
            serde_json::from_str(r#"{"version":1,"next_id":0,"current_group":9,"groups":[]}"#).unwrap();
        broken.normalize();
        assert_eq!(broken.groups.len(), 4);
        assert_eq!(broken.current_group, 0);
        assert!(broken.next_id > broken.groups.iter().map(|g| g.id).max().unwrap());
    }

    #[test]
    fn finished_timers_ring_until_dismissed() {
        let mut s = state();
        let a = s.add_from_template(0, 0).unwrap();
        let b = s.add_from_template(0, 0).unwrap();
        s.groups[0].timers[b].sound = false;
        s.start(0, a, 0);
        s.start(0, b, 0);
        assert_eq!(s.ringing_count(), 0);
        let (_, finished) = s.process_due(10 * 60_000);
        assert_eq!(finished.len(), 2);
        assert_eq!(s.ringing_count(), 1, "only the timer with sound rings");
        s.settings.sound = false;
        assert_eq!(s.ringing_count(), 0, "the global switch silences it");
        s.settings.sound = true;
        s.groups[0].timers[a].quiet = true;
        assert_eq!(s.ringing_count(), 0, "a quiet finish never rings");
        s.groups[0].timers[a].quiet = false;
        let id = s.groups[0].timers[a].id;
        assert_eq!(s.find(id), Some((0, a)));
        assert_eq!(s.dismiss_all(), vec![(0, a), (0, b)]);
        assert_eq!(s.ringing_count(), 0);
    }

    #[test]
    fn finished_ids_list_timers_until_something_is_done_about_them() {
        let mut s = state();
        let ids: Vec<u32> = (0..4)
            .map(|_| {
                let t = s.add_timer(0, "x", 1000, AnimChoice::None, false, true).unwrap();
                s.start(0, t, 0);
                s.groups[0].timers[t].id
            })
            .collect();
        assert_eq!(s.finished_ids(), "");
        s.settings.sound = false; // silent ones keep their notification too
        s.process_due(2000);
        assert_eq!(s.finished_ids(), format!("{},{},{},{}", ids[0], ids[1], ids[2], ids[3]));
        s.dismiss(0, 0);
        s.add_time(0, 1, 60_000, 3000);
        s.reset(0, 2);
        assert_eq!(s.finished_ids(), ids[3].to_string());
        s.remove_timer(0, 3);
        assert_eq!(s.finished_ids(), "");
    }

    #[test]
    fn chimes_resolve_through_template_and_settings() {
        let mut s = state();
        s.settings.chime = "neon".into();
        let a = s.add_from_template(0, 0).unwrap();
        assert_eq!(s.resolve_chime(0, a), "neon", "inherits the global chime");
        s.groups[0].template.chime = "bowl".into();
        assert_eq!(s.resolve_chime(0, a), "bowl", "then the template's");
        assert!(s.set_timer_chime(0, a, "glitch"));
        assert_eq!(s.resolve_chime(0, a), "glitch", "then the timer's own");
        assert!(!s.set_timer_chime(0, a, "nope"));

        s.set_timer_chime(0, a, "random");
        let mut last = String::new();
        for _ in 0..50 {
            let c = s.resolve_chime(0, a);
            assert!(CHIMES.contains(&c.as_str()));
            assert_ne!(c, last, "random never repeats back to back");
            last = c;
        }

        // The latest finished timer's chime rings.
        let b = s.add_from_template(0, 0).unwrap();
        s.set_timer_chime(0, a, "crystal");
        s.set_timer_chime(0, b, "pulse");
        s.start(0, a, 0);
        s.start(0, b, 1000);
        assert_eq!(s.ringing_chime(), "");
        s.process_due(20 * 60_000);
        assert_eq!(s.ringing_chime(), "pulse");
        s.dismiss(0, b);
        assert_eq!(s.ringing_chime(), "crystal");

        s.settings.chime = "bogus".into();
        s.groups[0].template.chime = "bogus".into();
        s.normalize();
        assert_eq!(s.settings.chime, "classic");
        assert_eq!(s.groups[0].template.chime, "inherit");
    }

    #[test]
    fn timers_move_within_and_between_groups() {
        let mut s = state();
        for _ in 0..3 {
            s.add_from_template(0, 0);
        }
        let ids: Vec<u32> = s.groups[0].timers.iter().map(|t| t.id).collect();
        assert!(s.move_timer(0, 0, 2));
        let moved: Vec<u32> = s.groups[0].timers.iter().map(|t| t.id).collect();
        assert_eq!(moved, vec![ids[1], ids[2], ids[0]]);
        assert!(!s.move_timer(0, 1, 1));
        assert!(!s.move_timer(0, 0, 3));

        s.start(0, 2, 0);
        assert_eq!(s.move_timer_to_group(0, 2, 1), Some(0));
        assert_eq!(s.groups[0].timers.len(), 2);
        assert_eq!(s.groups[1].timers[0].id, ids[0]);
        assert!(
            matches!(s.groups[1].timers[0].state, TimerState::Running { .. }),
            "keeps running"
        );
        assert_eq!(s.move_timer_to_group(1, 0, 1), None);
        assert_eq!(s.move_timer_to_group(1, 0, 9), None);
    }

    #[test]
    fn progress_styles_are_validated() {
        let mut s = state();
        let a = s.add_from_template(0, 0).unwrap();
        assert_eq!(s.groups[0].timers[a].progress, "inherit");
        assert!(s.set_timer_progress(0, a, "electric"));
        assert!(s.set_timer_progress(0, a, "random"));
        assert!(!s.set_timer_progress(0, a, "nope"));
        assert!(s.set_timer_progress(0, a, "hourglass"), "shapes are styles too");
        s.groups[0].template.progress = "flame".into();
        let b = s.add_from_template(0, 0).unwrap();
        assert_eq!(s.groups[0].timers[b].progress, "flame", "copied from the template");
        s.settings.progress = "inherit".into();
        s.groups[0].template.progress = "bogus".into();
        s.normalize();
        assert_eq!(s.settings.progress, "classic");
        assert_eq!(s.groups[0].template.progress, "inherit");
    }

    #[test]
    fn card_looks_are_validated() {
        let mut s = state();
        s.groups[0].template.card = "tide".into();
        let a = s.add_from_template(0, 0).unwrap();
        assert_eq!(s.groups[0].timers[a].card, "tide", "copied from the template");
        assert!(s.set_timer_card(0, a, "synthwave"));
        assert!(!s.set_timer_card(0, a, "nope"));
        s.settings.card = "bogus".into();
        s.normalize();
        assert_eq!(s.settings.card, "plain");
        let json = serde_json::to_string(&s.settings).unwrap();
        assert!(json.contains("\"card_look\":\"plain\""), "{json}");
    }

    #[test]
    fn ring_lights_default_to_off_and_are_validated() {
        let mut s = state();
        assert_eq!(s.settings.ring_light, "off");
        s.groups[0].template.light = "soft".into();
        let a = s.add_from_template(0, 0).unwrap();
        assert_eq!(s.groups[0].timers[a].light, "soft", "copied from the template");
        assert!(s.set_timer_light(0, a, "bright"));
        assert!(!s.set_timer_light(0, a, "blinding"));
        s.settings.ring_light = "inherit".into();
        s.groups[0].template.light = "blinding".into();
        s.groups[0].timers[a].light = "blinding".into();
        s.normalize();
        assert_eq!(s.settings.ring_light, "off");
        assert_eq!(s.groups[0].template.light, "inherit");
        assert_eq!(s.groups[0].timers[a].light, "inherit");
    }

    #[test]
    fn timer_colors_override_the_group_or_inherit_it() {
        let mut s = state();
        let a = s.add_from_template(0, 0).unwrap();
        let t = &s.groups[0].timers[a];
        assert_eq!(t.color, "inherit");
        assert_eq!(
            t.color_in(&s.groups[0]),
            s.groups[0].accent,
            "the group's color by default"
        );
        assert!(s.set_timer_color(0, a, "#EC4899"));
        assert_eq!(s.groups[0].timers[a].color, "#ec4899");
        assert!(s.set_timer_color(0, a, "none"), "no color at all");
        assert_eq!(s.groups[0].timers[a].color_in(&s.groups[0]), "none");
        assert!(!s.set_timer_color(0, a, "pink"));
        assert!(!s.set_timer_color(0, a, "#12345"));
        assert_eq!(s.groups[0].timers[a].color, "none", "a bad color changes nothing");
        // A timer moved to another group keeps its own color, or takes the
        // new group's.
        let b = s.add_from_template(0, 0).unwrap();
        let (moved, kept) = (
            s.move_timer_to_group(0, b, 1).unwrap(),
            s.move_timer_to_group(0, a, 1).unwrap(),
        );
        assert_eq!(s.groups[1].timers[moved].color_in(&s.groups[1]), s.groups[1].accent);
        assert_eq!(s.groups[1].timers[kept].color_in(&s.groups[1]), "none");
        // Groups can have no color too; anything unreadable is cleaned up.
        let g = s.add_group("Plain", "general", "none");
        assert_eq!(s.groups[g].accent, "none");
        s.groups[0].accent = "teal".into();
        s.groups[1].timers[moved].color = "#zzzzzz".into();
        s.normalize();
        assert_eq!(s.groups[0].accent, DEFAULT_ACCENT);
        assert_eq!(s.groups[1].timers[moved].color, "inherit");
        // Older configs have no timer colors.
        let old: Timer = serde_json::from_str(r#"{"id":1,"label":"x","duration_ms":1000,"state":"idle"}"#).unwrap();
        assert_eq!(old.color, "inherit");
    }

    #[test]
    fn things_start_with_no_color_and_old_groups_keep_theirs() {
        let mut s = state();
        assert!(s.groups.iter().all(|g| g.accent == NO_COLOR));
        let g = s.add_group("Mine", "general", "");
        assert_eq!(s.groups[g].accent, NO_COLOR);
        // A new timer follows its group, so it has no color until the group
        // gets one.
        let t = s.add_from_template(g, 0).unwrap();
        assert_eq!(s.groups[g].timers[t].color_in(&s.groups[g]), NO_COLOR);
        s.groups[g].accent = "#f97316".into();
        assert_eq!(s.groups[g].timers[t].color_in(&s.groups[g]), "#f97316");

        // A group from before the parts could be chosen colors everything.
        let old: Group = serde_json::from_str(r##"{"id":1,"name":"Old","icon":"work","accent":"#10b981"}"##).unwrap();
        assert_eq!(old.accent, "#10b981");
        assert_eq!(old.color_parts, ColorParts::default());
        assert!(old.color_parts.ring && old.color_parts.button && old.color_parts.card);
        let one: ColorParts = serde_json::from_str(r#"{"card":false}"#).unwrap();
        assert!(one.ring && one.button && !one.card);
    }

    #[test]
    fn a_timer_can_show_its_color_elsewhere_than_its_group() {
        let parts = |ring, button, card| ColorParts { ring, button, card };
        let mut s = state();
        let a = s.add_from_template(0, 0).unwrap();
        let b = s.add_from_template(0, 0).unwrap();
        s.groups[0].color_parts = parts(false, true, false);
        assert!(s.set_timer_color_parts(0, a, Some(parts(true, false, false))));
        assert!(!s.set_timer_color_parts(0, 9, None));
        let seen = |s: &State, t: usize| s.groups[0].timers[t].color_parts_in(&s.groups[0]);
        assert_eq!(seen(&s, a), parts(true, false, false), "its own choice");
        assert_eq!(seen(&s, b), parts(false, true, false), "the group's");
        s.groups[0].color_parts = parts(false, false, true);
        assert_eq!(seen(&s, a), parts(true, false, false), "whatever the group does");
        assert_eq!(seen(&s, b), parts(false, false, true));

        // Only a choice of its own is saved, and it survives a move.
        let json = serde_json::to_value(&s.groups[0].timers).unwrap();
        assert!(json[a].get("color_parts").is_some() && json[b].get("color_parts").is_none());
        let back: Vec<Timer> = serde_json::from_value(json).unwrap();
        assert_eq!(back[a].color_parts, Some(parts(true, false, false)));
        assert_eq!(back[b].color_parts, None);
        let moved = s.move_timer_to_group(0, a, 1).unwrap();
        assert_eq!(
            s.groups[1].timers[moved].color_parts_in(&s.groups[1]),
            parts(true, false, false)
        );
        assert!(s.set_timer_color_parts(1, moved, None));
        assert_eq!(
            s.groups[1].timers[moved].color_parts_in(&s.groups[1]),
            s.groups[1].color_parts
        );
    }

    #[test]
    fn digit_styles_default_and_are_validated() {
        let old: Settings = serde_json::from_str("{}").unwrap();
        assert_eq!(old.digits, "roll", "a config from before digit motion gets the default");
        let mut s = state();
        s.settings.digits = "flip".into();
        s.normalize();
        assert_eq!(s.settings.digits, "flip");
        s.settings.digits = "wobble".into();
        s.normalize();
        assert_eq!(s.settings.digits, "roll");
        s.settings.digits = "inherit".into();
        s.normalize();
        assert_eq!(s.settings.digits, "roll", "the setting has nothing to inherit from");
        // Timers and templates choose their own, or inherit.
        s.groups[0].template.digits = "drum".into();
        let a = s.add_from_template(0, 0).unwrap();
        assert_eq!(s.groups[0].timers[a].digits, "drum", "copied from the template");
        assert!(s.set_timer_digits(0, a, "random"));
        assert!(s.set_timer_digits(0, a, "inherit"));
        assert!(!s.set_timer_digits(0, a, "wobble"));
        s.groups[0].template.digits = "wobble".into();
        s.groups[0].timers[a].digits = "wobble".into();
        s.normalize();
        assert_eq!(s.groups[0].template.digits, "inherit");
        assert_eq!(s.groups[0].timers[a].digits, "inherit");
    }

    #[test]
    fn added_time_grows_the_run_the_ring_measures() {
        let mut s = state();
        let a = s.add_from_template(0, 0).unwrap(); // 5 min
        assert_eq!(s.groups[0].timers[a].span(), 300_000);
        s.start(0, a, 0);
        s.add_time(0, a, 60_000, 30_000); // 4:30 left, +1 min
        let t = &s.groups[0].timers[a];
        assert_eq!(t.span(), 360_000, "the run is now 6 minutes");
        assert_eq!(t.remaining_at(30_000), 330_000);
        // Pausing and resuming keeps the longer run.
        s.pause(0, a, 40_000);
        s.start(0, a, 50_000);
        assert_eq!(s.groups[0].timers[a].span(), 360_000);
        s.add_time(0, a, 60_000, 50_000);
        assert_eq!(s.groups[0].timers[a].span(), 420_000);
        // A fresh start or a reset goes back to the duration.
        s.reset(0, a);
        assert_eq!(s.groups[0].timers[a].span(), 300_000);
        // Snoozing a finished timer is a run of its own.
        s.start(0, a, 0);
        s.process_due(400_000);
        s.add_time(0, a, 60_000, 400_000);
        assert_eq!(s.groups[0].timers[a].span(), 60_000);
    }

    fn breathing() -> Routine {
        Routine {
            steps: vec![
                Step {
                    label: "Inhale".into(),
                    duration_ms: 4000,
                    sound: inherit(),
                },
                Step {
                    label: "Hold".into(),
                    duration_ms: 7000,
                    sound: inherit(),
                },
                Step {
                    label: "Exhale".into(),
                    duration_ms: 8000,
                    sound: inherit(),
                },
            ],
            rounds: 2,
            cue: true,
            pause_ms: None,
        }
    }

    #[test]
    fn routines_step_through_rounds_and_then_finish() {
        let mut s = state();
        s.settings.step_pause_ms = 0;
        let a = s.add_from_template(0, 0).unwrap();
        assert!(s.set_timer_routine(0, a, Some(breathing())));
        assert_eq!(s.groups[0].timers[a].remaining_at(0), 4000, "idle shows the first step");
        s.start(0, a, 0);
        assert_eq!(s.groups[0].timers[a].span(), 4000);

        let (_, f) = s.process_due(4000);
        assert_eq!(f.len(), 1);
        assert_eq!(f[0].step.as_deref(), Some("Hold"), "a step change is a cue");
        let t = &s.groups[0].timers[a];
        assert_eq!((t.step, t.round), (1, 0));
        assert_eq!(t.span(), 7000);
        assert_eq!(t.remaining_at(4000), 7000);

        // Asleep through several steps: catch up in one go.
        let (_, f) = s.process_due(4000 + 7000 + 8000 + 4000 + 1);
        assert_eq!(f[0].step.as_deref(), Some("Hold"));
        let t = &s.groups[0].timers[a];
        assert_eq!((t.step, t.round), (1, 1));

        // The last step of the last round finishes it, ringing.
        let (_, f) = s.process_due(60_000);
        assert!(f[0].step.is_none());
        assert!(matches!(s.groups[0].timers[a].state, TimerState::Finished { .. }));
        assert_eq!(s.ringing_count(), 1);

        // Dismissing puts it back at the start; so does starting again.
        s.dismiss(0, a);
        assert_eq!((s.groups[0].timers[a].step, s.groups[0].timers[a].round), (0, 0));
        s.start(0, a, 100_000);
        let t = &s.groups[0].timers[a];
        assert_eq!((t.step, t.round), (0, 0));
    }

    #[test]
    fn routines_pause_between_steps() {
        let mut s = state();
        assert_eq!(s.settings.step_pause_ms, DEFAULT_STEP_PAUSE_MS);
        let a = s.add_from_template(0, 0).unwrap();
        s.set_timer_routine(0, a, Some(breathing())); // 4, 7, 8 s, twice
        s.start(0, a, 0);
        assert_eq!(s.next_due(), Some(4000), "no pause before the first step");
        // The next step shows at once, whole, and counts after the pause.
        let (_, f) = s.process_due(4000);
        assert_eq!(f[0].step.as_deref(), Some("Hold"));
        assert_eq!(s.next_due(), Some(4000 + 1000 + 7000));
        let t = &s.groups[0].timers[a];
        assert_eq!((t.remaining_at(4000), t.remaining_at(5000)), (7000, 7000));
        assert_eq!(t.remaining_at(6000), 6000);
        // Time added during the pause leaves the pause as it is.
        s.add_time(0, a, 60_000, 4500);
        let t = &s.groups[0].timers[a];
        assert_eq!((t.span(), t.remaining_at(4500)), (67_000, 67_000));
        assert_eq!(t.remaining_at(6000), 66_000);
        s.add_time(0, a, -60_000, 4500);
        // Pausing the timer meanwhile keeps the whole step.
        s.pause(0, a, 4500);
        assert_eq!(s.groups[0].timers[a].state, TimerState::Paused { remaining_ms: 7000 });
        // Skipping while paused doesn't count the pause as time left.
        s.skip_step(0, a, 5000);
        assert_eq!(s.groups[0].timers[a].state, TimerState::Paused { remaining_ms: 8000 });

        // A routine's own pause wins, and changing it keeps the run going.
        s.start(0, a, 10_000);
        let mut own = breathing();
        own.pause_ms = Some(3000);
        assert!(s.set_timer_routine(0, a, Some(own.clone())));
        assert_eq!(s.next_due(), Some(18_000));
        s.process_due(18_000);
        assert_eq!(s.next_due(), Some(18_000 + 3000 + 4000));
        own.pause_ms = Some(0);
        s.set_timer_routine(0, a, Some(own.clone()));
        s.process_due(25_000);
        assert_eq!(s.next_due(), Some(25_000 + 7000));
        // Asleep through the rest: the pauses are caught up on too.
        own.pause_ms = Some(500);
        s.set_timer_routine(0, a, Some(own.clone()));
        s.process_due(100_000);
        assert_eq!(
            s.groups[0].timers[a].state,
            TimerState::Finished {
                at_ms: 32_000 + 500 + 8000
            }
        );
        // Other steps do start it over.
        own.steps.pop();
        s.dismiss(0, a);
        s.start(0, a, 0);
        s.set_timer_routine(0, a, Some(own.clone()));
        assert_eq!(s.groups[0].timers[a].state, TimerState::Idle);

        // Out of range is reined in, and None isn't stored.
        own.pause_ms = Some(60_000);
        assert_eq!(own.pause_or(0), i64::from(MAX_STEP_PAUSE_MS));
        assert_eq!(own.normalized().unwrap().pause_ms, Some(MAX_STEP_PAUSE_MS));
        assert!(!serde_json::to_string(&breathing()).unwrap().contains("pause_ms"));
        s.settings.step_pause_ms = 99_999;
        s.normalize();
        assert_eq!(s.settings.step_pause_ms, MAX_STEP_PAUSE_MS);
    }

    #[test]
    fn steps_have_sounds_of_their_own() {
        let mut s = state();
        s.settings.step_pause_ms = 0;
        s.settings.chime = "bowl".into();
        let a = s.add_from_template(0, 0).unwrap();
        s.set_timer_routine(0, a, Some(breathing()));
        s.start(0, a, 0);
        assert!(s.openings.is_empty(), "the chime only marks changes");
        let (_, f) = s.process_due(4000);
        assert_eq!((f[0].cue, f[0].chime.as_str()), (true, "bowl"), "the timer's chime");

        // Giving the steps sounds doesn't start the run over.
        let mut r = breathing();
        r.steps[0].sound = "voice-inhale".into();
        r.steps[1].sound = "none".into();
        r.steps[2].sound = "breath-out".into();
        assert!(s.set_timer_routine(0, a, Some(r.clone())));
        assert_eq!(s.groups[0].timers[a].step, 1);
        let (_, f) = s.process_due(11_000);
        assert_eq!((f[0].cue, f[0].chime.as_str()), (true, "breath-out"));
        let (_, f) = s.process_due(19_000);
        assert_eq!((f[0].cue, f[0].chime.as_str()), (true, "voice-inhale"));
        let (_, f) = s.process_due(23_000);
        assert_eq!(f[0].step.as_deref(), Some("Hold"));
        assert_eq!((f[0].cue, f[0].chime.as_str()), (false, ""), "a silent step");
        // The end still rings with the timer's chime.
        s.process_due(60_000);
        assert_eq!(s.ringing_chime(), "bowl");

        // A first step with its own sound is heard as the routine starts,
        // but not again when it goes on after a pause.
        s.dismiss(0, a);
        s.start(0, a, 100_000);
        let cues = std::mem::take(&mut s.openings);
        assert_eq!(cues.len(), 1);
        assert_eq!((cues[0].step.as_deref(), cues[0].cue), (Some("Inhale"), true));
        assert_eq!(cues[0].chime, "voice-inhale");
        s.pause(0, a, 101_000);
        s.start(0, a, 102_000);
        assert!(s.openings.is_empty());
        // Nor with cues off, or when it is silent.
        for silent in [(false, "voice-inhale"), (true, "none")] {
            s.reset(0, a);
            r.cue = silent.0;
            r.steps[0].sound = silent.1.into();
            s.set_timer_routine(0, a, Some(r.clone()));
            s.start(0, a, 0);
            assert!(s.openings.is_empty(), "{silent:?}");
        }

        // Random is a chime; an unknown name falls back to the timer's.
        r.steps[1].sound = "random".into();
        r.steps[2].sound = "voice-nope".into();
        s.groups[0].timers[a].routine = Some(r.clone());
        s.reset(0, a);
        s.start(0, a, 0);
        assert!(CHIMES.contains(&s.process_due(4000).1[0].chime.as_str()));
        assert_eq!(s.process_due(11_000).1[0].chime, "bowl");
        let clean = r.normalized().unwrap();
        assert_eq!(
            (clean.steps[1].sound.as_str(), clean.steps[2].sound.as_str()),
            ("random", "inherit")
        );

        // Older files have no sounds, and the default isn't stored.
        let old: Step = serde_json::from_str(r#"{"label":"A","duration_ms":1000}"#).unwrap();
        assert_eq!(old.sound, "inherit");
        assert!(!serde_json::to_string(&old).unwrap().contains("sound"));
    }

    #[test]
    fn every_sound_has_a_file() {
        let mut names: Vec<String> = CHIMES
            .iter()
            .skip(1)
            .chain(&BREATH_SOUNDS)
            .map(|n| n.to_string())
            .collect();
        names.extend(
            VOICES
                .iter()
                .flat_map(|v| SPOKEN_WORDS.iter().map(move |w| format!("{v}-{w}"))),
        );
        let dir = concat!(env!("CARGO_MANIFEST_DIR"), "/assets/sounds");
        for name in &names {
            assert!(valid_step_sound(name), "{name}");
            assert!(
                std::path::Path::new(&format!("{dir}/{name}.ogg")).exists(),
                "{name}.ogg"
            );
        }
        assert_eq!(std::fs::read_dir(dir).unwrap().count(), names.len(), "none unused");
        assert!(!valid_chime("voice-inhale", true), "not an alarm");
        assert!(!valid_step_sound("voice-") && !valid_step_sound("bowl-inhale"));
        for r in default_routines() {
            assert_eq!(r.routine.clone().normalized().unwrap(), r.routine, "{}", r.name);
        }
    }

    #[test]
    fn close_glow_defaults_and_cleans() {
        let old: Settings = serde_json::from_str(r#"{"view":"compact"}"#).unwrap();
        assert_eq!((old.close_glow.as_str(), old.close_mark), ("amber", false));
        let mut s = state();
        s.settings.close_glow = "beige".into();
        s.normalize();
        assert_eq!(s.settings.close_glow, "amber");
    }

    #[test]
    fn routines_skip_and_repeat_forever() {
        let mut s = state();
        let a = s.add_from_template(0, 0).unwrap();
        let mut r = breathing();
        r.rounds = 0;
        s.set_timer_routine(0, a, Some(r));
        s.start(0, a, 0);
        let f = s.skip_step(0, a, 1000).unwrap();
        assert_eq!(f.step.as_deref(), Some("Hold"));
        assert_eq!(s.groups[0].timers[a].remaining_at(1000), 7000);
        // Skipping while paused steps on and stays paused.
        s.pause(0, a, 2000);
        s.skip_step(0, a, 3000);
        let t = &s.groups[0].timers[a];
        assert_eq!(t.step, 2);
        assert_eq!(t.state, TimerState::Paused { remaining_ms: 8000 });
        // Endless: past the last round it keeps going.
        s.start(0, a, 3000);
        let (_, f) = s.process_due(3000 + 8000 + 4000 * 10 + 7000 * 10 + 8000 * 10);
        assert!(f[0].step.is_some());
        assert!(matches!(s.groups[0].timers[a].state, TimerState::Running { .. }));
        // An empty routine is no routine.
        let empty = Routine {
            steps: vec![],
            rounds: 1,
            cue: true,
            pause_ms: None,
        };
        s.set_timer_routine(0, a, Some(empty));
        assert!(s.groups[0].timers[a].routine.is_none());
    }

    #[test]
    fn timers_can_end_at_a_time_of_day() {
        use crate::localtime::minute_of_day;
        let now = 1_797_000_012_345;
        let minute = (minute_of_day(now) + 90) % DAY_MINUTES;
        let mut s = state();
        let t = s.add_timer(0, "Bus", 60_000, AnimChoice::None, false, true).unwrap();
        assert!(s.set_timer_ends_at(0, t, Some(minute), now));
        s.start(0, t, now);
        let end = next_time_of_day(minute, now);
        let timer = &s.groups[0].timers[t];
        assert_eq!(timer.state, TimerState::Running { end_ms: end });
        assert_eq!(timer.span(), end - now, "the ring starts full");
        assert!(
            !s.hold_start(0, t, 1400, now),
            "the clock doesn't wait for the animation"
        );

        // Pausing stops it; started later, it still ends at the same time.
        assert!(s.pause(0, t, now + 60_000));
        assert_eq!(s.groups[0].timers[t].state, TimerState::Idle);
        s.start(0, t, now + 600_000);
        assert_eq!(s.groups[0].timers[t].state, TimerState::Running { end_ms: end });

        // A new time re-aims the run, keeping what is behind it.
        let later = (minute + 30) % DAY_MINUTES;
        assert!(s.set_timer_ends_at(0, t, Some(later), now + 900_000));
        let timer = &s.groups[0].timers[t];
        assert_eq!(
            timer.state,
            TimerState::Running {
                end_ms: end + 1_800_000
            }
        );
        assert_eq!(timer.span(), end + 1_800_000 - (now + 600_000));

        let (_, f) = s.process_due(end + 1_800_000);
        assert!(!f[0].repeating && !f[0].daily);
        s.dismiss(0, t);

        // +1 min moves an idle one's time; repeating means every day.
        s.add_time(0, t, 60_000, now);
        assert_eq!(s.groups[0].timers[t].ends_at, Some((later + 1) % DAY_MINUTES));
        s.groups[0].timers[t].repeat = true;
        s.start(0, t, now);
        let due = s.next_due().unwrap();
        let (_, f) = s.process_due(due + 5);
        assert!(f[0].repeating && f[0].daily);
        let next = s.next_due().unwrap();
        assert!((23 * 3_600_000..=25 * 3_600_000).contains(&(next - due)));

        // It is one kind of timer at a time.
        s.set_timer_routine(0, t, Some(breathing()));
        assert_eq!(s.groups[0].timers[t].ends_at, None);
        s.set_timer_ends_at(0, t, Some(5), now);
        assert!(s.groups[0].timers[t].routine.is_none());
        s.set_timer_ends_at(0, t, None, now);
        assert_eq!(s.groups[0].timers[t].ends_at, None);

        // Templates pass it on, and nonsense is dropped.
        s.groups[1].template.ends_at = Some(600);
        let u = s.add_from_template(1, now).unwrap();
        assert_eq!(s.groups[1].timers[u].ends_at, Some(600));
        s.groups[1].timers[u].ends_at = Some(1440);
        s.normalize();
        assert_eq!(s.groups[1].timers[u].ends_at, None);
        assert_eq!(
            (valid_ends_at(-1), valid_ends_at(0), valid_ends_at(1440)),
            (None, Some(0), None)
        );
    }

    #[test]
    fn saved_routines_default_round_trip_and_clean() {
        // Old settings files without the field get the built-in routines.
        let old: Settings = serde_json::from_str(r#"{"view":"compact"}"#).unwrap();
        assert_eq!(old.routines, default_routines());
        assert_eq!(old.durations, default_durations());
        assert_eq!(old.step_pause_ms, DEFAULT_STEP_PAUSE_MS);
        assert_eq!(
            normalize_durations(vec![300, 0, 10, 300, 400_000, 59]),
            vec![10, 59, 300]
        );
        // Stored flat, and read back the same.
        let json = serde_json::to_string(&old.routines[1]).unwrap();
        assert!(json.contains(r#""name":"Box breathing""#) && json.contains(r#""rounds":6"#));
        assert_eq!(serde_json::from_str::<SavedRoutine>(&json).unwrap(), old.routines[1]);
        // An emptied list stays empty.
        let mut s = Settings::default();
        s.routines.clear();
        let back: Settings = serde_json::from_str(&serde_json::to_string(&s).unwrap()).unwrap();
        assert!(back.routines.is_empty());
        // Cleaning: names trimmed or filled in, empty routines dropped.
        let list: Vec<SavedRoutine> = serde_json::from_str(
            r#"[{"name":"  ","steps":[{"label":"A","duration_ms":5000}]},
                {"name":"Empty","steps":[]},
                {"name":" Mine ","steps":[{"label":"B","duration_ms":0},{"label":"C","duration_ms":3000}],"rounds":2}]"#,
        )
        .unwrap();
        let clean = normalize_routines(list);
        assert_eq!(clean.len(), 2);
        assert_eq!(clean[0].name, "Routine");
        assert_eq!(clean[1].name, "Mine");
        assert_eq!(clean[1].routine.steps.len(), 1);
        assert_eq!(clean[1].routine.rounds, 2);
    }
}
