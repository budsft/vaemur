//! Loads and saves the state file atomically.

use crate::model::State;
use std::fs;
use std::io::Write;
use std::path::{Path, PathBuf};

pub fn default_path() -> PathBuf {
    let base = std::env::var_os("XDG_CONFIG_HOME")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .or_else(|| std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".config")))
        .unwrap_or_else(|| PathBuf::from("."));
    base.join("vaemur").join("state.json")
}

/// Reads the state; a missing file gives the first-run defaults. A file
/// that can't be parsed is kept aside as `state.json.bad` so nothing the
/// user made is silently lost.
pub fn load(path: &Path) -> State {
    let mut state = match fs::read(path) {
        Ok(bytes) => match serde_json::from_slice::<State>(&bytes) {
            Ok(s) => s,
            Err(e) => {
                eprintln!("vaemur: {} is unreadable ({e}); starting fresh", path.display());
                let _ = fs::rename(path, path.with_extension("json.bad"));
                State::default()
            }
        },
        Err(_) => State::default(),
    };
    state.normalize();
    state
}

/// The interface size (percent) saved in the state file, read before Qt
/// starts. Reads only that one value, and leaves an unreadable file for
/// `load` to deal with.
pub fn interface_size(path: &Path) -> u32 {
    let size = fs::read(path)
        .ok()
        .and_then(|bytes| serde_json::from_slice::<serde_json::Value>(&bytes).ok())
        .and_then(|v| v.pointer("/settings/interface_size")?.as_u64())
        .map_or(100, |n| u32::try_from(n).unwrap_or(u32::MAX));
    crate::model::clamp_interface_size(size)
}

pub fn save(path: &Path, state: &State) -> std::io::Result<()> {
    if let Some(dir) = path.parent() {
        fs::create_dir_all(dir)?;
    }
    let json = serde_json::to_vec_pretty(state).map_err(std::io::Error::other)?;
    let tmp = path.with_extension("json.tmp");
    {
        let mut f = fs::File::create(&tmp)?;
        f.write_all(&json)?;
        f.sync_data()?;
    }
    fs::rename(&tmp, path)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::model::AnimChoice;

    fn tmpdir(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("vaemur-test-{name}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&d);
        d
    }

    #[test]
    fn round_trip() {
        let dir = tmpdir("rt");
        let path = dir.join("state.json");
        let mut s = State::default();
        s.add_timer(1, "Eggs", 420_000, AnimChoice::Random, false, true);
        save(&path, &s).unwrap();
        let back = load(&path);
        assert_eq!(back.groups[1].timers[0].label, "Eggs");
        assert_eq!(back.groups, s.groups);
        let _ = fs::remove_dir_all(dir);
    }

    #[test]
    fn interface_size_before_startup() {
        let dir = tmpdir("size");
        let path = dir.join("state.json");
        assert_eq!(interface_size(&path), 100);
        let mut s = State::default();
        s.settings.interface_size = 125;
        save(&path, &s).unwrap();
        assert_eq!(interface_size(&path), 125);
        fs::write(&path, br#"{"settings":{"interface_size":900}}"#).unwrap();
        assert_eq!(interface_size(&path), 150);
        fs::write(&path, b"{ not json").unwrap();
        assert_eq!(interface_size(&path), 100);
        assert!(path.exists(), "left for load() to set aside");
        let _ = fs::remove_dir_all(dir);
    }

    #[test]
    fn missing_and_corrupt_files() {
        let dir = tmpdir("bad");
        let path = dir.join("state.json");
        assert_eq!(load(&path).groups.len(), 4);
        fs::create_dir_all(&dir).unwrap();
        fs::write(&path, b"{ not json").unwrap();
        assert_eq!(load(&path).groups.len(), 4);
        assert!(path.with_extension("json.bad").exists());
        let _ = fs::remove_dir_all(dir);
    }
}
