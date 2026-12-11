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
pub fn finished_text(label: &str, group: &str, repeating: bool) -> (String, String) {
    let name = if label.is_empty() { "Timer" } else { label };
    if repeating {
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
                let (summary, body) = finished_text(&f.label, &f.group, f.repeating);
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
    use super::finished_text;

    #[test]
    fn notification_text() {
        assert_eq!(
            finished_text("Pasta", "Cooking", false),
            ("Pasta is done".into(), "Cooking".into())
        );
        assert_eq!(
            finished_text("", "Work", true),
            ("Timer — round done".into(), "Work · next round started".into())
        );
    }
}
