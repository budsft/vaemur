//! State for background mode: no QML, no window, just the timers. The C++
//! controller calls these when its wall-clock timer fires.

use crate::app::now_ms;
use crate::model::{State, TimerState};
use crate::store;
use std::cell::RefCell;

thread_local! {
    static STATE: RefCell<Option<State>> = const { RefCell::new(None) };
}

fn with_state<R>(f: impl FnOnce(&mut State) -> R) -> R {
    STATE.with(|cell| {
        let mut slot = cell.borrow_mut();
        let state = slot.get_or_insert_with(|| store::load(&store::default_path()));
        f(state)
    })
}

fn clean(s: &str) -> String {
    s.replace(['\t', '\n'], " ")
}

/// Text for a finished timer's notification: (summary, body).
pub fn finished_text(label: &str, group: &str, repeating: bool, daily: bool) -> (String, String) {
    let name = if label.is_empty() { "Timer" } else { label };
    if daily {
        (format!("{name} is done"), format!("{group} · again tomorrow"))
    } else if repeating {
        (format!("{name} — round done"), format!("{group} · next round started"))
    } else {
        (format!("{name} is done"), group.to_owned())
    }
}

fn save(s: &State) {
    if let Err(e) = store::save(&store::default_path(), s) {
        eprintln!("vaemur: could not save state: {e}");
    }
}

/// One line per finished timer: summary, body, sound (0/1), notify (0/1),
/// the id a "Dismiss" button acts on (-1 for a repeating timer, which keeps
/// running), the chime, and the step a routine moved on to (empty for a
/// real finish), separated by tabs.
pub fn bg_process_due() -> Vec<String> {
    with_state(|s| {
        let (changed, finished) = s.process_due(now_ms());
        if !changed.is_empty() {
            save(s);
        }
        let (sound, notify) = (s.settings.sound, s.settings.notify);
        finished
            .into_iter()
            .map(|f| {
                let (summary, body) = finished_text(&f.label, &f.group, f.repeating, f.daily);
                let step = f.step.as_deref().map(clean).unwrap_or_default();
                // A step change cues only when the routine wants it.
                let audible = f.sound && sound && (f.step.is_none() || f.cue);
                format!(
                    "{}\t{}\t{}\t{}\t{}\t{}\t{}",
                    clean(&summary),
                    clean(&body),
                    u8::from(audible),
                    u8::from(notify && f.step.is_none()),
                    if f.repeating || f.step.is_some() {
                        -1
                    } else {
                        i64::from(f.id)
                    },
                    f.chime,
                    step
                )
            })
            .collect()
    })
}

pub fn bg_next_due() -> f64 {
    with_state(|s| s.next_due().map(|v| v as f64).unwrap_or(0.0))
}

pub fn bg_running_count() -> i32 {
    with_state(|s| s.count_state(1) as i32)
}

pub fn bg_ringing_count() -> i32 {
    with_state(|s| s.ringing_count() as i32)
}

pub fn bg_finished_timers() -> String {
    with_state(|s| s.finished_ids())
}

pub fn bg_ringing_chime() -> String {
    with_state(|s| s.ringing_chime())
}

/// Dismisses one finished timer by id, or every finished timer when `id`
/// is negative.
pub fn bg_dismiss(id: i32) {
    with_state(|s| {
        let changed = match u32::try_from(id) {
            Ok(id) => s.find(id).is_some_and(|(g, t)| s.dismiss(g, t)),
            Err(_) => !s.dismiss_all().is_empty(),
        };
        if changed {
            save(s);
        }
    })
}

pub fn bg_snooze(id: i32, ms: i32) {
    with_state(|s| {
        let Ok(id) = u32::try_from(id) else { return };
        if let Some((g, t)) = s.find(id) {
            if s.add_time(g, t, i64::from(ms), now_ms()) {
                save(s);
            }
        }
    })
}

/// The most timers the tray menu lists.
const TRAY_TIMERS: usize = 6;

/// The timers the tray menu lists, one "label\tendMs\tstep" line each:
/// finished ones first (endMs 0, still ringing), then running ones, soonest
/// first. `step` is a running routine's current step (its end time is only
/// the step's), and empty otherwise.
pub fn tray_lines(s: &State) -> String {
    let mut done = Vec::new();
    let mut running = Vec::new();
    for g in &s.groups {
        for t in &g.timers {
            let label = clean(if t.label.is_empty() { "Timer" } else { &t.label });
            let step = t
                .routine()
                .map(|r| {
                    let n = t.step.min(r.steps.len() - 1);
                    let name = clean(&r.steps[n].label);
                    if name.is_empty() {
                        format!("Step {}", n + 1)
                    } else {
                        name
                    }
                })
                .unwrap_or_default();
            match t.state {
                TimerState::Finished { .. } => done.push((label, 0, String::new())),
                TimerState::Running { end_ms } => running.push((label, end_ms, step)),
                _ => {}
            }
        }
    }
    running.sort_by_key(|&(_, end, _)| end);
    done.into_iter()
        .chain(running)
        .take(TRAY_TIMERS)
        .map(|(label, end, step)| format!("{label}\t{end}\t{step}"))
        .collect::<Vec<_>>()
        .join("\n")
}

pub fn bg_tray_timers() -> String {
    with_state(|s| tray_lines(s))
}

pub fn bg_featured() -> String {
    with_state(|s| match s.featured() {
        Some((g, t)) => {
            let timer = &s.groups[g].timers[t];
            match timer.state {
                TimerState::Running { end_ms } => {
                    let label = if timer.label.is_empty() { "Timer" } else { &timer.label };
                    format!("{}\t{end_ms}", clean(label))
                }
                _ => String::new(),
            }
        }
        None => String::new(),
    })
}

#[cfg(test)]
mod tests {
    use super::{finished_text, tray_lines};
    use crate::model::{State, TimerState};

    #[test]
    fn tray_lists_ringing_then_soonest_running() {
        let mut s = State::default();
        for g in &mut s.groups {
            g.timers.clear();
        }
        let a = s
            .add_timer(0, "Bread", 60_000, Default::default(), false, true)
            .unwrap();
        let b = s
            .add_timer(0, "Tea\tbag", 60_000, Default::default(), false, true)
            .unwrap();
        let c = s.add_timer(0, "", 60_000, Default::default(), false, true).unwrap();
        s.add_timer(0, "Idle", 60_000, Default::default(), false, true).unwrap();
        s.groups[0].timers[a].state = TimerState::Running { end_ms: 9_000 };
        s.groups[0].timers[b].state = TimerState::Running { end_ms: 5_000 };
        s.groups[0].timers[c].state = TimerState::Finished { at_ms: 1_000 };
        assert_eq!(tray_lines(&s), "Timer\t0\t\nTea bag\t5000\t\nBread\t9000\t");
        // A routine shows its step, not just when the step ends.
        let steps = vec![crate::model::Step {
            label: "Inhale".into(),
            duration_ms: 4_000,
            sound: "inherit".into(),
        }];
        let routine = crate::model::Routine {
            steps,
            rounds: 2,
            cue: true,
            pause_ms: None,
        };
        s.groups[0].timers[a].routine = Some(routine);
        assert!(tray_lines(&s).ends_with("Bread\t9000\tInhale"), "{}", tray_lines(&s));
        for i in 0..8 {
            let t = s
                .add_timer(1, &format!("R{i}"), 60_000, Default::default(), false, true)
                .unwrap();
            s.groups[1].timers[t].state = TimerState::Running { end_ms: 20_000 + i };
        }
        assert_eq!(tray_lines(&s).lines().count(), 6, "the menu stays short");
    }

    #[test]
    fn notification_text() {
        assert_eq!(
            finished_text("Pasta", "Cooking", false, false),
            ("Pasta is done".into(), "Cooking".into())
        );
        assert_eq!(
            finished_text("", "Work", true, false),
            ("Timer — round done".into(), "Work · next round started".into())
        );
        assert_eq!(
            finished_text("Standup", "Work", true, true),
            ("Standup is done".into(), "Work · again tomorrow".into())
        );
    }
}
