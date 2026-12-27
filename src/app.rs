//! `App`: the QML singleton that owns the state. It is also the list model
//! of the current group's timers, so a delegate only re-evaluates when its
//! own row changes, never on a clock tick.

use crate::model::{AnimChoice, Finished, Routine, State, TimerState};
use crate::store;
use core::pin::Pin;
use cxx_qt::CxxQtType;
use cxx_qt_lib::{QByteArray, QHash, QHashPair_i32_QByteArray, QModelIndex, QString, QVariant, QVector};
use std::path::PathBuf;

#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!(<QtCore/QAbstractListModel>);
        type QAbstractListModel;

        include!("cxx-qt-lib/qmodelindex.h");
        type QModelIndex = cxx_qt_lib::QModelIndex;
        include!("cxx-qt-lib/qvariant.h");
        type QVariant = cxx_qt_lib::QVariant;
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
        include!("cxx-qt-lib/qhash.h");
        type QHash_i32_QByteArray = cxx_qt_lib::QHash<cxx_qt_lib::QHashPair_i32_QByteArray>;
        include!("cxx-qt-lib/qvector.h");
        type QVector_i32 = cxx_qt_lib::QVector<i32>;
    }

    unsafe extern "RustQt" {
        #[qobject]
        #[base = QAbstractListModel]
        #[qml_element]
        #[qml_singleton]
        #[qproperty(i32, current_group, cxx_name = "currentGroup", READ, WRITE = set_current_group_checked, NOTIFY)]
        #[qproperty(QString, groups_json, cxx_name = "groupsJson", READ, NOTIFY)]
        #[qproperty(QString, settings_json, cxx_name = "settingsJson", READ, NOTIFY)]
        #[qproperty(QString, featured_json, cxx_name = "featuredJson", READ, NOTIFY)]
        #[qproperty(f64, next_due_ms, cxx_name = "nextDueMs", READ, NOTIFY)]
        #[qproperty(i32, running_count, cxx_name = "runningCount", READ, NOTIFY)]
        #[qproperty(i32, active_count, cxx_name = "activeCount", READ, NOTIFY)]
        /// Finished timers whose chime rings until they are dismissed.
        #[qproperty(i32, ringing_count, cxx_name = "ringingCount", READ, NOTIFY)]
        /// The chime the ringing plays (empty when nothing rings).
        #[qproperty(QString, ringing_chime, cxx_name = "ringingChime", READ, NOTIFY)]
        /// Ids of the finished timers, comma-separated.
        #[qproperty(QString, finished_ids, cxx_name = "finishedIds", READ, NOTIFY)]
        type App = super::AppRust;
    }

    // -- list model plumbing ------------------------------------------------
    unsafe extern "RustQt" {
        #[qinvokable]
        #[cxx_override]
        #[cxx_name = "rowCount"]
        fn row_count(self: &App, parent: &QModelIndex) -> i32;

        #[qinvokable]
        #[cxx_override]
        fn data(self: &App, index: &QModelIndex, role: i32) -> QVariant;

        #[qinvokable]
        #[cxx_override]
        #[cxx_name = "roleNames"]
        fn role_names(self: &App) -> QHash_i32_QByteArray;

        #[inherit]
        fn index(self: &App, row: i32, column: i32, parent: &QModelIndex) -> QModelIndex;

        #[inherit]
        #[cxx_name = "beginInsertRows"]
        unsafe fn begin_insert_rows(self: Pin<&mut App>, parent: &QModelIndex, first: i32, last: i32);
        #[inherit]
        #[cxx_name = "endInsertRows"]
        unsafe fn end_insert_rows(self: Pin<&mut App>);
        #[inherit]
        #[cxx_name = "beginRemoveRows"]
        unsafe fn begin_remove_rows(self: Pin<&mut App>, parent: &QModelIndex, first: i32, last: i32);
        #[inherit]
        #[cxx_name = "endRemoveRows"]
        unsafe fn end_remove_rows(self: Pin<&mut App>);
        #[inherit]
        #[cxx_name = "beginMoveRows"]
        unsafe fn begin_move_rows(
            self: Pin<&mut App>,
            source_parent: &QModelIndex,
            source_first: i32,
            source_last: i32,
            destination_parent: &QModelIndex,
            destination_child: i32,
        ) -> bool;
        #[inherit]
        #[cxx_name = "endMoveRows"]
        unsafe fn end_move_rows(self: Pin<&mut App>);
        #[inherit]
        #[cxx_name = "beginResetModel"]
        unsafe fn begin_reset_model(self: Pin<&mut App>);
        #[inherit]
        #[cxx_name = "endResetModel"]
        unsafe fn end_reset_model(self: Pin<&mut App>);

        #[inherit]
        #[qsignal]
        #[cxx_name = "dataChanged"]
        fn data_changed(self: Pin<&mut App>, top_left: &QModelIndex, bottom_right: &QModelIndex, roles: &QVector_i32);
    }

    // -- API for QML --------------------------------------------------------
    #[auto_cxx_name]
    unsafe extern "RustQt" {
        fn set_current_group_checked(self: Pin<&mut App>, value: i32);

        /// A timer finished. `sound` is false when the timer or the global
        /// setting has sound off.
        #[qsignal]
        fn timer_finished(
            self: Pin<&mut App>,
            timer_id: i32,
            group: QString,
            label: QString,
            sound: bool,
            chime: QString,
            repeating: bool,
            daily: bool,
        );

        /// A routine moved on to its next step, or began with one that has a
        /// sound of its own: play `chime` as a cue (when `cue`).
        #[qsignal]
        fn routine_step(self: Pin<&mut App>, timer_id: i32, label: QString, step: QString, cue: bool, chime: QString);

        #[qinvokable]
        fn add_group(self: Pin<&mut App>, name: &QString, icon: &QString, accent: &QString) -> i32;
        #[qinvokable]
        fn edit_group(self: Pin<&mut App>, group: i32, name: &QString, icon: &QString, accent: &QString);
        /// Chooses what the group's timers show their color on.
        #[qinvokable]
        fn set_group_color_parts(self: Pin<&mut App>, group: i32, ring: bool, button: bool, card: bool);
        #[qinvokable]
        fn remove_group(self: Pin<&mut App>, group: i32) -> bool;
        #[qinvokable]
        fn move_group(self: Pin<&mut App>, from: i32, to: i32);
        #[qinvokable]
        fn set_template(
            self: Pin<&mut App>,
            group: i32,
            label: &QString,
            duration_ms: f64,
            animation: &QString,
            repeat: bool,
            sound: bool,
            auto_start: bool,
        );

        /// Sets the template's chime: a name, "random" or "inherit".
        #[qinvokable]
        fn set_template_chime(self: Pin<&mut App>, group: i32, chime: &QString);
        /// Sets the template's progress style: a style, "random" or "inherit".
        #[qinvokable]
        fn set_template_progress(self: Pin<&mut App>, group: i32, style: &QString);
        /// Makes a timer a routine, from JSON ({"steps":[{"label","duration_ms",
        /// "sound"}],"rounds","cue"}); an empty string makes it a plain timer again.
        #[qinvokable]
        fn set_timer_routine(self: Pin<&mut App>, group: i32, row: i32, json: &QString);
        /// The same for a group's template.
        #[qinvokable]
        fn set_template_routine(self: Pin<&mut App>, group: i32, json: &QString);
        /// Makes a timer end at a time of day (a minute, local time), or run
        /// for its duration again when negative.
        #[qinvokable]
        fn set_timer_ends_at(self: Pin<&mut App>, group: i32, row: i32, minute: i32);
        /// The same for a group's template.
        #[qinvokable]
        fn set_template_ends_at(self: Pin<&mut App>, group: i32, minute: i32);
        /// The timers the tray menu lists: "label\tendMs\tstep" lines,
        /// finished ones (endMs 0) first, then running ones, soonest first.
        #[qinvokable]
        fn tray_timers(self: &App) -> QString;
        /// Adds time to a timer by id (a snooze from its notification).
        #[qinvokable]
        fn add_time_id(self: Pin<&mut App>, timer_id: i32, ms: f64);
        /// Jumps a routine to its next step.
        #[qinvokable]
        fn skip_step(self: Pin<&mut App>, group: i32, row: i32);
        /// Sets the template's card look: a look, "random" or "inherit".
        #[qinvokable]
        fn set_template_card(self: Pin<&mut App>, group: i32, look: &QString);
        /// Sets a timer's card look: a look, "random" or "inherit".
        #[qinvokable]
        fn set_timer_card(self: Pin<&mut App>, group: i32, row: i32, look: &QString);
        /// Sets a timer's digit style: a style, "random" or "inherit".
        #[qinvokable]
        fn set_timer_digits(self: Pin<&mut App>, group: i32, row: i32, style: &QString);
        /// The same for a group's template.
        #[qinvokable]
        fn set_template_digits(self: Pin<&mut App>, group: i32, style: &QString);
        /// Sets the light a timer's ring casts: "off", "soft", "bright" or
        /// "inherit".
        #[qinvokable]
        fn set_timer_light(self: Pin<&mut App>, group: i32, row: i32, light: &QString);
        /// The same for a group's template.
        #[qinvokable]
        fn set_template_light(self: Pin<&mut App>, group: i32, light: &QString);
        /// Sets a timer's color: "#rrggbb", "none" or "inherit" (its group's).
        #[qinvokable]
        fn set_timer_color(self: Pin<&mut App>, group: i32, row: i32, color: &QString);
        /// Sets what a timer's color shows on, as JSON ({ring, button,
        /// card}), or "" for its group's choice.
        #[qinvokable]
        fn set_timer_color_parts(self: Pin<&mut App>, group: i32, row: i32, json: &QString);
        /// Sets a timer's progress style: a style, "random" or "inherit".
        #[qinvokable]
        fn set_timer_progress(self: Pin<&mut App>, group: i32, row: i32, style: &QString);
        /// Sets a timer's chime: a name, "random" or "inherit".
        #[qinvokable]
        fn set_timer_chime(self: Pin<&mut App>, group: i32, row: i32, chime: &QString);

        /// Adds a timer to `group` from its template; returns the row.
        #[qinvokable]
        fn add_timer(self: Pin<&mut App>, group: i32) -> i32;
        #[qinvokable]
        fn add_custom_timer(
            self: Pin<&mut App>,
            group: i32,
            label: &QString,
            duration_ms: f64,
            animation: &QString,
            repeat: bool,
            sound: bool,
            start: bool,
        ) -> i32;
        #[qinvokable]
        fn edit_timer(
            self: Pin<&mut App>,
            group: i32,
            row: i32,
            label: &QString,
            duration_ms: f64,
            animation: &QString,
            repeat: bool,
            sound: bool,
        );
        #[qinvokable]
        fn remove_timer(self: Pin<&mut App>, group: i32, row: i32);
        /// Moves a timer to another place in its group.
        #[qinvokable]
        fn move_timer(self: Pin<&mut App>, group: i32, from: i32, to: i32);
        /// Moves a timer to the end of another group; returns its new row.
        #[qinvokable]
        fn move_timer_to_group(self: Pin<&mut App>, group: i32, row: i32, target: i32) -> i32;
        #[qinvokable]
        fn toggle(self: Pin<&mut App>, group: i32, row: i32);
        #[qinvokable]
        fn reset(self: Pin<&mut App>, group: i32, row: i32);
        #[qinvokable]
        fn add_time(self: Pin<&mut App>, group: i32, row: i32, ms: f64);
        /// Holds a timer that just started for its start animation (ms).
        #[qinvokable]
        fn hold_start(self: Pin<&mut App>, group: i32, row: i32, ms: f64);
        /// hold_start, by timer id.
        #[qinvokable]
        fn hold_start_id(self: Pin<&mut App>, timer_id: i32, ms: f64);
        #[qinvokable]
        fn dismiss(self: Pin<&mut App>, group: i32, row: i32);
        /// Starts every idle or paused timer in the group, or pauses them all
        /// when some are running.
        #[qinvokable]
        fn toggle_all(self: Pin<&mut App>, group: i32);
        #[qinvokable]
        fn dismiss_all(self: Pin<&mut App>);
        /// Dismisses a finished timer by id (from a notification's button).
        #[qinvokable]
        fn dismiss_id(self: Pin<&mut App>, timer_id: i32);

        #[qinvokable]
        fn set_setting(self: Pin<&mut App>, key: &QString, value: &QString);
        #[qinvokable]
        fn save_window_size(self: Pin<&mut App>, view: &QString, width: i32, height: i32);

        /// One timer as JSON (for the editor), or "null".
        #[qinvokable]
        fn timer_json(self: &App, group: i32, row: i32) -> QString;

        /// Finishes every due timer. Called when Native.due fires.
        #[qinvokable]
        fn process_due(self: Pin<&mut App>);
    }

    impl cxx_qt::Initialize for App {}
}

// Roles, in the order of `role_names`.
const ROLE_ID: i32 = 0x0100;
const ROLE_LABEL: i32 = 0x0101;
const ROLE_DURATION: i32 = 0x0102;
const ROLE_STATE: i32 = 0x0103;
const ROLE_END: i32 = 0x0104;
const ROLE_REMAINING: i32 = 0x0105;
const ROLE_ANIM_KIND: i32 = 0x0106;
const ROLE_START_SERIAL: i32 = 0x0107;
const ROLE_REPEAT: i32 = 0x0108;
const ROLE_ANIMATION: i32 = 0x0109;
const ROLE_SOUND: i32 = 0x010A;
const ROLE_FINISHED_AT: i32 = 0x010B;
const ROLE_PROGRESS: i32 = 0x010C;
const ROLE_CARD: i32 = 0x010D;
const ROLE_SPAN: i32 = 0x010E;
const ROLE_ROUTINE: i32 = 0x010F;
const ROLE_STEP: i32 = 0x0110;
const ROLE_ROUND: i32 = 0x0111;
const ROLE_DIGITS: i32 = 0x0112;
const ROLE_COLOR: i32 = 0x0113;
const ROLE_ENDS_AT: i32 = 0x0114;
const ROLE_LIGHT: i32 = 0x0115;
const ROLE_COLOR_PARTS: i32 = 0x0116;

pub struct AppRust {
    current_group: i32,
    groups_json: QString,
    settings_json: QString,
    featured_json: QString,
    next_due_ms: f64,
    running_count: i32,
    active_count: i32,
    ringing_count: i32,
    ringing_chime: QString,
    finished_ids: QString,
    state: State,
    path: PathBuf,
}

impl Default for AppRust {
    fn default() -> Self {
        AppRust {
            current_group: 0,
            groups_json: QString::default(),
            settings_json: QString::default(),
            featured_json: QString::default(),
            next_due_ms: 0.0,
            running_count: 0,
            active_count: 0,
            ringing_count: 0,
            ringing_chime: QString::default(),
            finished_ids: QString::default(),
            state: State::default(),
            path: store::default_path(),
        }
    }
}

pub fn now_ms() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0)
}

fn idx(v: i32) -> usize {
    if v < 0 {
        usize::MAX
    } else {
        v as usize
    }
}

fn qs(s: &str) -> QString {
    QString::from(s)
}

impl cxx_qt::Initialize for qobject::App {
    fn initialize(mut self: Pin<&mut Self>) {
        let path = self.path.clone();
        let mut state = store::load(&path);
        // Timers that ran out while Vaemur was closed finish now, quietly
        // marked as finished; the UI still shows them so nothing is missed.
        let (changed, finished) = state.process_due(now_ms());
        for (g, t) in changed {
            state.groups[g].timers[t].quiet = true;
        }
        let current = state.current_group as i32;
        {
            let mut rust = self.as_mut().rust_mut();
            rust.state = state;
            rust.current_group = current;
        }
        self.as_mut().refresh(true);
        if !finished.is_empty() {
            self.as_mut().persist();
        }
    }
}

impl qobject::App {
    // -- model --------------------------------------------------------------

    fn current(&self) -> usize {
        self.state.current_group
    }

    pub fn row_count(&self, _parent: &QModelIndex) -> i32 {
        self.state
            .groups
            .get(self.current())
            .map(|g| g.timers.len() as i32)
            .unwrap_or(0)
    }

    pub fn data(&self, index: &QModelIndex, role: i32) -> QVariant {
        let Some(t) = self.state.timer(self.current(), idx(index.row())) else {
            return QVariant::default();
        };
        let (end, remaining, finished_at) = match t.state {
            TimerState::Idle => (0, t.step_duration(), 0),
            TimerState::Running { end_ms } => (end_ms, 0, 0),
            TimerState::Paused { remaining_ms } => (0, remaining_ms, 0),
            TimerState::Finished { at_ms } => (0, 0, at_ms),
        };
        match role {
            ROLE_ID => QVariant::from(&(t.id as i32)),
            ROLE_LABEL => QVariant::from(&qs(&t.label)),
            ROLE_DURATION => QVariant::from(&(t.duration_ms as f64)),
            ROLE_STATE => QVariant::from(&t.state.code()),
            ROLE_END => QVariant::from(&(end as f64)),
            ROLE_REMAINING => QVariant::from(&(remaining as f64)),
            ROLE_ANIM_KIND => QVariant::from(&qs(t.last_anim.map(|k| k.name()).unwrap_or(""))),
            ROLE_START_SERIAL => QVariant::from(&(t.start_serial as i32)),
            ROLE_REPEAT => QVariant::from(&t.repeat),
            ROLE_ANIMATION => QVariant::from(&qs(t.animation.name())),
            ROLE_SOUND => QVariant::from(&t.sound),
            ROLE_FINISHED_AT => QVariant::from(&(finished_at as f64)),
            ROLE_PROGRESS => QVariant::from(&qs(&t.progress)),
            ROLE_CARD => QVariant::from(&qs(&t.card)),
            ROLE_SPAN => QVariant::from(&(t.span() as f64)),
            ROLE_ROUTINE => QVariant::from(&qs(&t
                .routine()
                .map(|r| serde_json::to_string(r).unwrap_or_default())
                .unwrap_or_default())),
            ROLE_STEP => QVariant::from(&(t.step as i32)),
            ROLE_ROUND => QVariant::from(&(t.round as i32)),
            ROLE_DIGITS => QVariant::from(&qs(&t.digits)),
            ROLE_COLOR => QVariant::from(&qs(&t.color)),
            ROLE_COLOR_PARTS => QVariant::from(&qs(&t
                .color_parts
                .map(|p| serde_json::to_string(&p).unwrap_or_default())
                .unwrap_or_default())),
            ROLE_LIGHT => QVariant::from(&qs(&t.light)),
            ROLE_ENDS_AT => QVariant::from(&ends_at_or_none(t.ends_at)),
            _ => QVariant::default(),
        }
    }

    pub fn role_names(&self) -> QHash<QHashPair_i32_QByteArray> {
        let mut roles = QHash::<QHashPair_i32_QByteArray>::default();
        for (role, name) in [
            (ROLE_ID, "timerId"),
            (ROLE_LABEL, "label"),
            (ROLE_DURATION, "durationMs"),
            (ROLE_STATE, "timerState"),
            (ROLE_END, "endMs"),
            (ROLE_REMAINING, "remainingMs"),
            (ROLE_ANIM_KIND, "animKind"),
            (ROLE_START_SERIAL, "startSerial"),
            (ROLE_REPEAT, "repeat"),
            (ROLE_ANIMATION, "animation"),
            (ROLE_SOUND, "sound"),
            (ROLE_FINISHED_AT, "finishedAt"),
            (ROLE_PROGRESS, "progressStyle"),
            (ROLE_CARD, "cardLook"),
            (ROLE_SPAN, "spanMs"),
            (ROLE_ROUTINE, "routineJson"),
            (ROLE_STEP, "stepIndex"),
            (ROLE_ROUND, "round"),
            (ROLE_DIGITS, "digitStyle"),
            (ROLE_COLOR, "colorChoice"),
            (ROLE_ENDS_AT, "endsAt"),
            (ROLE_LIGHT, "ringLight"),
            (ROLE_COLOR_PARTS, "colorPartsJson"),
        ] {
            roles.insert(role, QByteArray::from(name));
        }
        roles
    }

    fn row_changed(mut self: Pin<&mut Self>, group: usize, row: usize) {
        if group != self.current() {
            return;
        }
        let i = self.index(row as i32, 0, &QModelIndex::default());
        self.as_mut().data_changed(&i, &i, &QVector::<i32>::default());
    }

    fn reset_model(mut self: Pin<&mut Self>, f: impl FnOnce(&mut State)) {
        unsafe { self.as_mut().begin_reset_model() };
        f(&mut self.as_mut().rust_mut().state);
        unsafe { self.as_mut().end_reset_model() };
    }

    // -- derived properties ------------------------------------------------

    /// Recomputes the JSON and summary properties after any change.
    fn refresh(mut self: Pin<&mut Self>, settings_too: bool) {
        let now = now_ms();
        let state = &self.state;
        let groups: Vec<serde_json::Value> = state
            .groups
            .iter()
            .map(|g| {
                let running = g
                    .timers
                    .iter()
                    .filter(|t| matches!(t.state, TimerState::Running { .. }))
                    .count();
                let finished = g
                    .timers
                    .iter()
                    .filter(|t| matches!(t.state, TimerState::Finished { .. }))
                    .count();
                serde_json::json!({
                    "id": g.id,
                    "name": g.name,
                    "icon": g.icon,
                    "accent": g.accent,
                    "colorParts": g.color_parts,
                    "count": g.timers.len(),
                    "running": running,
                    "finished": finished,
                    "template": g.template,
                })
            })
            .collect();
        let groups_json = qs(&serde_json::Value::Array(groups).to_string());

        let featured = match state.featured() {
            Some((gi, ti)) => {
                let g = &state.groups[gi];
                let t = &g.timers[ti];
                let end = match t.state {
                    TimerState::Running { end_ms } => end_ms,
                    _ => 0,
                };
                serde_json::json!({
                    "group": gi,
                    "row": ti,
                    "groupName": g.name,
                    "accent": t.color_in(g),
                    "colorParts": t.color_parts_in(g),
                    "icon": g.icon,
                    "label": t.label,
                    "state": t.state.code(),
                    "endMs": end,
                    "remainingMs": t.remaining_at(now),
                    "durationMs": t.duration_ms,
                    "spanMs": t.span(),
                    "routine": t.routine(),
                    "endsAt": ends_at_or_none(t.ends_at),
                    "step": t.step,
                    "round": t.round,
                    "id": t.id,
                    "startSerial": t.start_serial,
                    "animKind": t.last_anim.map(|k| k.name()).unwrap_or(""),
                    "progress": t.progress,
                    "templateProgress": g.template.progress,
                    "digits": t.digits,
                    "templateDigits": g.template.digits,
                    "light": t.light,
                    "templateLight": g.template.light,
                })
            }
            None => serde_json::Value::Null,
        };
        let featured_json = qs(&featured.to_string());
        let next_due = state.next_due().map(|v| v as f64).unwrap_or(0.0);
        let running = state.count_state(1) as i32;
        let active = (state.count_state(1) + state.count_state(2) + state.count_state(3)) as i32;
        let ringing = state.ringing_count() as i32;
        let ringing_chime = qs(&state.ringing_chime());
        let finished_ids = qs(&state.finished_ids());
        let settings_json = settings_too.then(|| qs(&serde_json::to_string(&state.settings).unwrap_or_default()));
        let current = state.current_group as i32;

        let mut rust = self.as_mut().rust_mut();
        let groups_changed = rust.groups_json != groups_json;
        let featured_changed = rust.featured_json != featured_json;
        let due_changed = rust.next_due_ms != next_due;
        let running_changed = rust.running_count != running;
        let active_changed = rust.active_count != active;
        let ringing_changed = rust.ringing_count != ringing;
        let chime_changed = rust.ringing_chime != ringing_chime;
        let finished_changed = rust.finished_ids != finished_ids;
        let current_changed = rust.current_group != current;
        let settings_changed = settings_json.as_ref().is_some_and(|s| *s != rust.settings_json);
        rust.groups_json = groups_json;
        rust.featured_json = featured_json;
        rust.next_due_ms = next_due;
        rust.running_count = running;
        rust.active_count = active;
        rust.ringing_count = ringing;
        rust.ringing_chime = ringing_chime;
        rust.finished_ids = finished_ids;
        rust.current_group = current;
        if let Some(s) = settings_json {
            rust.settings_json = s;
        }

        if groups_changed {
            self.as_mut().groups_json_changed();
        }
        if featured_changed {
            self.as_mut().featured_json_changed();
        }
        if due_changed {
            self.as_mut().next_due_ms_changed();
        }
        if running_changed {
            self.as_mut().running_count_changed();
        }
        if active_changed {
            self.as_mut().active_count_changed();
        }
        if finished_changed {
            self.as_mut().finished_ids_changed();
        }
        if chime_changed {
            self.as_mut().ringing_chime_changed();
        }
        if ringing_changed {
            self.as_mut().ringing_count_changed();
        }
        if current_changed {
            self.as_mut().current_group_changed();
        }
        if settings_changed {
            self.as_mut().settings_json_changed();
        }
    }

    fn persist(&self) {
        if let Err(e) = store::save(&self.path, &self.state) {
            eprintln!("vaemur: could not save {}: {e}", self.path.display());
        }
    }

    /// Common tail of every timer action.
    fn after_timer_change(mut self: Pin<&mut Self>, group: usize, row: usize) {
        self.as_mut().row_changed(group, row);
        self.as_mut().refresh(false);
        self.persist();
    }

    // -- groups -------------------------------------------------------------

    pub fn set_current_group_checked(mut self: Pin<&mut Self>, value: i32) {
        let target = idx(value);
        if target >= self.state.groups.len() || target == self.current() {
            return;
        }
        self.as_mut().reset_model(|s| s.current_group = target);
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn add_group(mut self: Pin<&mut Self>, name: &QString, icon: &QString, accent: &QString) -> i32 {
        let g = self
            .as_mut()
            .rust_mut()
            .state
            .add_group(&name.to_string(), &icon.to_string(), &accent.to_string());
        self.as_mut().refresh(false);
        self.persist();
        g as i32
    }

    pub fn edit_group(mut self: Pin<&mut Self>, group: i32, name: &QString, icon: &QString, accent: &QString) {
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.name = name.to_string().trim().to_owned();
            g.icon = icon.to_string();
            let accent = accent.to_string();
            if crate::model::valid_color(&accent, false) {
                g.accent = accent;
            }
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn set_group_color_parts(mut self: Pin<&mut Self>, group: i32, ring: bool, button: bool, card: bool) {
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.color_parts = crate::model::ColorParts { ring, button, card };
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn remove_group(mut self: Pin<&mut Self>, group: i32) -> bool {
        let g = idx(group);
        if g >= self.state.groups.len() || self.state.groups.len() <= 1 {
            return false;
        }
        self.as_mut().reset_model(|s| {
            s.remove_group(g);
        });
        self.as_mut().refresh(false);
        self.persist();
        true
    }

    pub fn move_group(mut self: Pin<&mut Self>, from: i32, to: i32) {
        // The current group keeps its timers, so the model rows are unchanged.
        if self.as_mut().rust_mut().state.move_group(idx(from), idx(to)) {
            self.as_mut().refresh(false);
            self.persist();
        }
    }

    #[allow(clippy::too_many_arguments)]
    pub fn set_template(
        mut self: Pin<&mut Self>,
        group: i32,
        label: &QString,
        duration_ms: f64,
        animation: &QString,
        repeat: bool,
        sound: bool,
        auto_start: bool,
    ) {
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.template.label = label.to_string().trim().to_owned();
            g.template.duration_ms = (duration_ms as i64).clamp(1000, crate::model::MAX_DURATION_MS);
            g.template.animation = AnimChoice::parse(&animation.to_string());
            g.template.repeat = repeat;
            g.template.sound = sound;
            g.template.auto_start = auto_start;
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn set_template_chime(mut self: Pin<&mut Self>, group: i32, chime: &QString) {
        let chime = chime.to_string();
        if !crate::model::valid_chime(&chime, true) {
            return;
        }
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.template.chime = chime;
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn set_template_progress(mut self: Pin<&mut Self>, group: i32, style: &QString) {
        let style = style.to_string();
        if !crate::model::valid_progress(&style, true) {
            return;
        }
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.template.progress = style;
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn set_timer_routine(self: Pin<&mut Self>, group: i32, row: i32, json: &QString) {
        let routine = parse_routine(&json.to_string());
        self.timer_action(group, row, |s, g, t, _| s.set_timer_routine(g, t, routine));
    }

    pub fn set_template_routine(mut self: Pin<&mut Self>, group: i32, json: &QString) {
        let routine = parse_routine(&json.to_string()).and_then(Routine::normalized);
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.template.routine = routine;
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn set_timer_ends_at(self: Pin<&mut Self>, group: i32, row: i32, minute: i32) {
        let ends_at = crate::model::valid_ends_at(minute);
        self.timer_action(group, row, |s, g, t, now| s.set_timer_ends_at(g, t, ends_at, now));
    }

    pub fn set_template_ends_at(mut self: Pin<&mut Self>, group: i32, minute: i32) {
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.template.ends_at = crate::model::valid_ends_at(minute);
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn tray_timers(&self) -> QString {
        qs(&crate::background::tray_lines(&self.state))
    }

    pub fn add_time_id(self: Pin<&mut Self>, timer_id: i32, ms: f64) {
        let Some((g, t)) = u32::try_from(timer_id).ok().and_then(|id| self.state.find(id)) else {
            return;
        };
        self.add_time(g as i32, t as i32, ms);
    }

    pub fn skip_step(mut self: Pin<&mut Self>, group: i32, row: i32) {
        let (g, t) = (idx(group), idx(row));
        let now = now_ms();
        let Some(f) = self.as_mut().rust_mut().state.skip_step(g, t, now) else {
            return;
        };
        self.as_mut().after_timer_change(g, t);
        self.as_mut().announce(f);
    }

    pub fn set_template_card(mut self: Pin<&mut Self>, group: i32, look: &QString) {
        let look = look.to_string();
        if !crate::model::valid_card(&look, true) {
            return;
        }
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.template.card = look;
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn set_timer_card(self: Pin<&mut Self>, group: i32, row: i32, look: &QString) {
        let look = look.to_string();
        self.timer_action(group, row, |s, g, t, _| s.set_timer_card(g, t, &look));
    }

    pub fn set_timer_digits(self: Pin<&mut Self>, group: i32, row: i32, style: &QString) {
        let style = style.to_string();
        self.timer_action(group, row, |s, g, t, _| s.set_timer_digits(g, t, &style));
    }

    pub fn set_template_digits(mut self: Pin<&mut Self>, group: i32, style: &QString) {
        let style = style.to_string();
        if !crate::model::valid_digits(&style, true) {
            return;
        }
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.template.digits = style;
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn set_timer_light(self: Pin<&mut Self>, group: i32, row: i32, light: &QString) {
        let light = light.to_string();
        self.timer_action(group, row, |s, g, t, _| s.set_timer_light(g, t, &light));
    }

    pub fn set_template_light(mut self: Pin<&mut Self>, group: i32, light: &QString) {
        let light = light.to_string();
        if !crate::model::valid_ring_light(&light, true) {
            return;
        }
        {
            let mut rust = self.as_mut().rust_mut();
            let Some(g) = rust.state.groups.get_mut(idx(group)) else {
                return;
            };
            g.template.light = light;
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn set_timer_color(self: Pin<&mut Self>, group: i32, row: i32, color: &QString) {
        let color = color.to_string();
        self.timer_action(group, row, |s, g, t, _| s.set_timer_color(g, t, &color));
    }

    pub fn set_timer_color_parts(self: Pin<&mut Self>, group: i32, row: i32, json: &QString) {
        let json = json.to_string();
        let parts = if json.is_empty() {
            None
        } else if let Ok(parts) = serde_json::from_str(&json) {
            Some(parts)
        } else {
            return;
        };
        self.timer_action(group, row, |s, g, t, _| s.set_timer_color_parts(g, t, parts));
    }

    pub fn set_timer_progress(self: Pin<&mut Self>, group: i32, row: i32, style: &QString) {
        let style = style.to_string();
        self.timer_action(group, row, |s, g, t, _| s.set_timer_progress(g, t, &style));
    }

    pub fn set_timer_chime(self: Pin<&mut Self>, group: i32, row: i32, chime: &QString) {
        let chime = chime.to_string();
        self.timer_action(group, row, |s, g, t, _| s.set_timer_chime(g, t, &chime));
    }

    // -- timers -------------------------------------------------------------

    fn insert_row_with(mut self: Pin<&mut Self>, group: usize, f: impl FnOnce(&mut State) -> Option<usize>) -> i32 {
        let is_current = group == self.current();
        let row = self.state.groups.get(group).map(|g| g.timers.len()).unwrap_or(0) as i32;
        if is_current {
            unsafe { self.as_mut().begin_insert_rows(&QModelIndex::default(), row, row) };
        }
        let added = f(&mut self.as_mut().rust_mut().state);
        if is_current {
            unsafe { self.as_mut().end_insert_rows() };
        }
        self.as_mut().refresh(false);
        self.persist();
        self.announce_openings();
        added.map(|v| v as i32).unwrap_or(-1)
    }

    pub fn add_timer(self: Pin<&mut Self>, group: i32) -> i32 {
        let g = idx(group);
        if g >= self.state.groups.len() {
            return -1;
        }
        let now = now_ms();
        self.insert_row_with(g, |s| s.add_from_template(g, now))
    }

    #[allow(clippy::too_many_arguments)]
    pub fn add_custom_timer(
        self: Pin<&mut Self>,
        group: i32,
        label: &QString,
        duration_ms: f64,
        animation: &QString,
        repeat: bool,
        sound: bool,
        start: bool,
    ) -> i32 {
        let g = idx(group);
        if g >= self.state.groups.len() {
            return -1;
        }
        let label = label.to_string();
        let anim = AnimChoice::parse(&animation.to_string());
        let now = now_ms();
        self.insert_row_with(g, |s| {
            let t = s.add_timer(g, &label, duration_ms as i64, anim, repeat, sound)?;
            if start {
                s.start(g, t, now);
            }
            Some(t)
        })
    }

    #[allow(clippy::too_many_arguments)]
    pub fn edit_timer(
        mut self: Pin<&mut Self>,
        group: i32,
        row: i32,
        label: &QString,
        duration_ms: f64,
        animation: &QString,
        repeat: bool,
        sound: bool,
    ) {
        let (g, t) = (idx(group), idx(row));
        let anim = AnimChoice::parse(&animation.to_string());
        if self
            .as_mut()
            .rust_mut()
            .state
            .edit_timer(g, t, &label.to_string(), duration_ms as i64, anim, repeat, sound)
        {
            self.after_timer_change(g, t);
        }
    }

    pub fn remove_timer(mut self: Pin<&mut Self>, group: i32, row: i32) {
        let (g, t) = (idx(group), idx(row));
        if self.state.timer(g, t).is_none() {
            return;
        }
        let is_current = g == self.current();
        if is_current {
            unsafe { self.as_mut().begin_remove_rows(&QModelIndex::default(), row, row) };
        }
        self.as_mut().rust_mut().state.remove_timer(g, t);
        if is_current {
            unsafe { self.as_mut().end_remove_rows() };
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn move_timer(mut self: Pin<&mut Self>, group: i32, from: i32, to: i32) {
        let g = idx(group);
        let count = self.state.groups.get(g).map(|g| g.timers.len()).unwrap_or(0);
        if from < 0 || to < 0 || from == to || from as usize >= count || to as usize >= count {
            return;
        }
        let is_current = g == self.current();
        // Qt counts the destination before the move: one past `to` downward.
        let moved = !is_current
            || unsafe {
                self.as_mut().begin_move_rows(
                    &QModelIndex::default(),
                    from,
                    from,
                    &QModelIndex::default(),
                    if to > from { to + 1 } else { to },
                )
            };
        if !moved {
            return;
        }
        self.as_mut().rust_mut().state.move_timer(g, from as usize, to as usize);
        if is_current {
            unsafe { self.as_mut().end_move_rows() };
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    pub fn move_timer_to_group(mut self: Pin<&mut Self>, group: i32, row: i32, target: i32) -> i32 {
        let (g, t, dest) = (idx(group), idx(row), idx(target));
        if g == dest || dest >= self.state.groups.len() || self.state.timer(g, t).is_none() {
            return -1;
        }
        let current = self.current();
        if g == current {
            unsafe { self.as_mut().begin_remove_rows(&QModelIndex::default(), row, row) };
        }
        let at = self.as_mut().rust_mut().state.move_timer_to_group(g, t, dest);
        if g == current {
            unsafe { self.as_mut().end_remove_rows() };
        } else if dest == current {
            // Rows of the shown group changed under the view.
            self.as_mut().reset_model(|_| {});
        }
        self.as_mut().refresh(false);
        self.persist();
        at.map(|v| v as i32).unwrap_or(-1)
    }

    fn timer_action(
        mut self: Pin<&mut Self>,
        group: i32,
        row: i32,
        f: impl FnOnce(&mut State, usize, usize, i64) -> bool,
    ) {
        let (g, t) = (idx(group), idx(row));
        let now = now_ms();
        if f(&mut self.as_mut().rust_mut().state, g, t, now) {
            self.as_mut().after_timer_change(g, t);
            self.announce_openings();
        }
    }

    pub fn toggle(self: Pin<&mut Self>, group: i32, row: i32) {
        self.timer_action(group, row, |s, g, t, now| s.toggle(g, t, now));
    }

    pub fn reset(self: Pin<&mut Self>, group: i32, row: i32) {
        self.timer_action(group, row, |s, g, t, _| s.reset(g, t));
    }

    pub fn add_time(self: Pin<&mut Self>, group: i32, row: i32, ms: f64) {
        self.timer_action(group, row, |s, g, t, now| s.add_time(g, t, ms as i64, now));
    }

    pub fn hold_start(self: Pin<&mut Self>, group: i32, row: i32, ms: f64) {
        self.timer_action(group, row, |s, g, t, now| s.hold_start(g, t, ms as i64, now));
    }

    pub fn hold_start_id(self: Pin<&mut Self>, timer_id: i32, ms: f64) {
        let Some((g, t)) = u32::try_from(timer_id).ok().and_then(|id| self.state.find(id)) else {
            return;
        };
        self.hold_start(g as i32, t as i32, ms);
    }

    pub fn dismiss(self: Pin<&mut Self>, group: i32, row: i32) {
        self.timer_action(group, row, |s, g, t, _| s.dismiss(g, t));
    }

    pub fn toggle_all(mut self: Pin<&mut Self>, group: i32) {
        let g = idx(group);
        let Some(count) = self.state.groups.get(g).map(|g| g.timers.len()) else {
            return;
        };
        let now = now_ms();
        let any_running = self.state.groups[g]
            .timers
            .iter()
            .any(|t| matches!(t.state, TimerState::Running { .. }));
        let mut changed = Vec::new();
        {
            let mut rust = self.as_mut().rust_mut();
            for t in 0..count {
                let state = rust.state.groups[g].timers[t].state;
                let did = match (any_running, state) {
                    (true, TimerState::Running { .. }) => rust.state.pause(g, t, now),
                    (false, TimerState::Idle | TimerState::Paused { .. }) => rust.state.start(g, t, now),
                    _ => false,
                };
                if did {
                    changed.push(t);
                }
            }
        }
        if changed.is_empty() {
            return;
        }
        for t in changed {
            self.as_mut().row_changed(g, t);
        }
        self.as_mut().refresh(false);
        self.persist();
        self.announce_openings();
    }

    pub fn dismiss_id(self: Pin<&mut Self>, timer_id: i32) {
        let Some((g, t)) = u32::try_from(timer_id).ok().and_then(|id| self.state.find(id)) else {
            return;
        };
        self.timer_action(g as i32, t as i32, |s, g, t, _| s.dismiss(g, t));
    }

    pub fn dismiss_all(mut self: Pin<&mut Self>) {
        let changed = self.as_mut().rust_mut().state.dismiss_all();
        if changed.is_empty() {
            return;
        }
        for (g, t) in changed {
            self.as_mut().row_changed(g, t);
        }
        self.as_mut().refresh(false);
        self.persist();
    }

    // -- settings -----------------------------------------------------------

    pub fn set_setting(mut self: Pin<&mut Self>, key: &QString, value: &QString) {
        let key = key.to_string();
        let value = value.to_string();
        let truthy = value == "true";
        {
            let mut rust = self.as_mut().rust_mut();
            let s = &mut rust.state.settings;
            match key.as_str() {
                "animation" => {
                    let c = AnimChoice::parse(&value);
                    s.animation = if c == AnimChoice::Inherit {
                        AnimChoice::Random
                    } else {
                        c
                    };
                }
                "view" if matches!(value.as_str(), "mini" | "compact" | "regular" | "focus") => s.view = value,
                "tabs" if matches!(value.as_str(), "top" | "left") => s.tabs = value,
                "card_size" => s.card_size = value.parse::<u8>().unwrap_or(1).min(2),
                "interface_size" => match value.parse::<u32>() {
                    Ok(percent) => s.interface_size = crate::model::clamp_interface_size(percent),
                    Err(_) => return,
                },
                "show_in_taskbar" => s.show_in_taskbar = truthy,
                "keep_above_mini" => s.keep_above_mini = truthy,
                "close_glow" if crate::model::valid_close_glow(&value) => s.close_glow = value,
                "close_mark" => s.close_mark = truthy,
                "smooth_ring" => s.smooth_ring = truthy,
                "ring_weight" if crate::model::valid_ring_weight(&value) => s.ring_weight = value,
                "ring_light" if crate::model::valid_ring_light(&value, false) => s.ring_light = value,
                "ring_ends" if crate::model::valid_ring_ends(&value) => s.ring_ends = value,
                "animated_ring_ends" if crate::model::valid_ring_ends(&value) => s.animated_ring_ends = value,
                "sound" => s.sound = truthy,
                "chime" if crate::model::valid_chime(&value, false) => s.chime = value,
                "progress" if crate::model::valid_progress(&value, false) => s.progress = value,
                "card_look" if crate::model::valid_card(&value, false) => s.card = value,
                "digits" if crate::model::valid_digits(&value, false) => s.digits = value,
                "notify" => s.notify = truthy,
                "reduce_motion" => s.reduce_motion = truthy,
                "routines" => match serde_json::from_str(&value) {
                    Ok(list) => s.routines = crate::model::normalize_routines(list),
                    Err(e) => {
                        eprintln!("vaemur: bad routines: {e}");
                        return;
                    }
                },
                "step_pause_ms" => match value.parse::<u32>() {
                    Ok(ms) => s.step_pause_ms = ms.min(crate::model::MAX_STEP_PAUSE_MS),
                    Err(_) => return,
                },
                "durations" => match serde_json::from_str(&value) {
                    Ok(list) => s.durations = crate::model::normalize_durations(list),
                    Err(e) => {
                        eprintln!("vaemur: bad durations: {e}");
                        return;
                    }
                },
                "reset_durations" => s.durations = crate::model::default_durations(),
                // Puts back the built-in routines that were deleted.
                "restore_routines" => {
                    for d in crate::model::default_routines() {
                        if s.routines.len() < crate::model::MAX_SAVED_ROUTINES
                            && !s.routines.iter().any(|r| r.name == d.name)
                        {
                            s.routines.push(d);
                        }
                    }
                }
                _ => {
                    eprintln!("vaemur: unknown setting {key}");
                    return;
                }
            }
        }
        self.as_mut().refresh(true);
        self.persist();
    }

    pub fn save_window_size(mut self: Pin<&mut Self>, view: &QString, width: i32, height: i32) {
        if width < 100 || height < 40 {
            return;
        }
        let view = view.to_string();
        {
            let mut rust = self.as_mut().rust_mut();
            if rust.state.settings.sizes.get(&view) == Some(&[width, height]) {
                return;
            }
            rust.state.settings.sizes.insert(view, [width, height]);
        }
        self.as_mut().refresh(true);
        self.persist();
    }

    pub fn timer_json(&self, group: i32, row: i32) -> QString {
        match self.state.timer(idx(group), idx(row)) {
            Some(t) => qs(&serde_json::json!({
                "label": t.label,
                "durationMs": t.duration_ms,
                "animation": t.animation.name(),
                "repeat": t.repeat,
                "sound": t.sound,
                "chime": t.chime,
                "progress": t.progress,
                "card": t.card,
                "digits": t.digits,
                "light": t.light,
                "color": t.color,
                "colorParts": t.color_parts,
                "routine": t.routine(),
                "endsAt": ends_at_or_none(t.ends_at),
                "state": t.state.code(),
            })
            .to_string()),
            None => qs("null"),
        }
    }

    // -- time ---------------------------------------------------------------

    pub fn process_due(mut self: Pin<&mut Self>) {
        let now = now_ms();
        let (changed, finished) = self.as_mut().rust_mut().state.process_due(now);
        if changed.is_empty() {
            // Still refresh: after a clock change the next deadline may move.
            self.as_mut().refresh(false);
            return;
        }
        for (g, t) in changed {
            self.as_mut().row_changed(g, t);
        }
        self.as_mut().refresh(false);
        self.persist();
        for f in finished {
            self.as_mut().announce(f);
        }
    }

    /// Announces the first steps of routines that just started.
    fn announce_openings(mut self: Pin<&mut Self>) {
        for f in std::mem::take(&mut self.as_mut().rust_mut().state.openings) {
            self.as_mut().announce(f);
        }
    }

    /// Tells QML a timer finished, or a routine stepped on.
    fn announce(mut self: Pin<&mut Self>, f: Finished) {
        let sound = f.sound && self.state.settings.sound;
        match f.step {
            Some(step) => {
                self.as_mut()
                    .routine_step(f.id as i32, qs(&f.label), qs(&step), f.cue && sound, qs(&f.chime))
            }
            None => self.as_mut().timer_finished(
                f.id as i32,
                qs(&f.group),
                qs(&f.label),
                sound,
                qs(&f.chime),
                f.repeating,
                f.daily,
            ),
        }
    }
}

/// A time of day for QML: -1 for none.
fn ends_at_or_none(ends_at: Option<u32>) -> i32 {
    ends_at.map_or(-1, |m| m as i32)
}

/// A routine from the editors' JSON; None for "" or anything unreadable.
fn parse_routine(json: &str) -> Option<Routine> {
    if json.trim().is_empty() {
        return None;
    }
    serde_json::from_str::<Routine>(json).ok()
}
