//! Bindings to the C++ desktop-integration shim (`src/native/shim.cpp`),
//! plus the state functions its background mode calls back into.

pub use crate::background::{
    bg_dismiss, bg_featured, bg_finished_timers, bg_next_due, bg_process_due, bg_ringing_chime, bg_ringing_count,
    bg_running_count, bg_snooze, bg_tray_timers,
};

#[cxx_qt::bridge]
pub mod ffi {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;

        include!("vaemur/src/native/shim.h");
        /// Claims the single-instance D-Bus name. Returns false if another
        /// Vaemur is running (it was asked to show itself).
        #[cxx_name = "vaemurNativeInit"]
        fn native_init(start_view: &QString) -> bool;

        /// Runs the window-less background mode; returns the exit code.
        #[cxx_name = "vaemurRunBackground"]
        fn run_background() -> i32;
    }

    extern "Rust" {
        /// Finishes due timers and saves; one
        /// "summary\tbody\tsound\tnotify\tdismissId\tchime\tstep" line per finished
        /// timer.
        fn bg_process_due() -> Vec<String>;
        /// Earliest end time of a running timer (ms since epoch), or 0.
        fn bg_next_due() -> f64;
        fn bg_running_count() -> i32;
        /// Finished timers whose chime rings until dismissed.
        fn bg_ringing_count() -> i32;
        /// Ids of the finished timers, comma-separated.
        fn bg_finished_timers() -> String;
        /// The chime the ringing plays.
        fn bg_ringing_chime() -> String;
        /// Dismisses a finished timer by id, or all of them when negative.
        fn bg_dismiss(id: i32);
        /// Adds `ms` to a finished timer (a snooze from its notification).
        fn bg_snooze(id: i32, ms: i32);
        /// "label\tendMs" of the soonest running timer, or "".
        fn bg_featured() -> String;
        /// The timers the tray menu lists: "label\tendMs\tstep" lines (endMs
        /// 0 for a finished one, still ringing; step for a routine).
        fn bg_tray_timers() -> String;
    }
}
