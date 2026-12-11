use cxx_qt_build::{CxxQtBuilder, QResource, QResources, QmlFile, QmlModule};
use std::path::{Path, PathBuf};
use std::process::Command;

const SINGLETONS: &[&str] = &["Clock.qml", "FrameClock.qml", "Util.qml", "Ui.qml"];

fn sorted_files(dir: &str, ext: &str) -> Vec<PathBuf> {
    let mut files: Vec<PathBuf> = std::fs::read_dir(dir)
        .unwrap_or_else(|e| panic!("reading {dir}: {e}"))
        .filter_map(|e| e.ok().map(|e| e.path()))
        .filter(|p| p.extension().is_some_and(|x| x == ext))
        .collect();
    files.sort();
    files
}

/// Finds Qt's `qsb` shader baker: $QSB, then Qt's libexec/bin dirs, then PATH.
fn qsb() -> PathBuf {
    if let Some(p) = std::env::var_os("QSB") {
        return p.into();
    }
    let qmake = std::env::var("QMAKE").unwrap_or_else(|_| "qmake6".into());
    for var in ["QT_HOST_LIBEXECS", "QT_HOST_BINS", "QT_INSTALL_BINS"] {
        if let Ok(out) = Command::new(&qmake).args(["-query", var]).output() {
            let dir = String::from_utf8_lossy(&out.stdout).trim().to_owned();
            let candidate = Path::new(&dir).join("qsb");
            if !dir.is_empty() && candidate.exists() {
                return candidate;
            }
        }
    }
    for dir in [
        "/usr/lib/qt6/bin",
        "/usr/lib/qt6/libexec",
        "/usr/lib/x86_64-linux-gnu/qt6/bin",
        "/usr/lib/x86_64-linux-gnu/qt6/libexec",
    ] {
        let candidate = Path::new(dir).join("qsb");
        if candidate.exists() {
            return candidate;
        }
    }
    "qsb".into()
}

fn main() {
    let out_dir = PathBuf::from(std::env::var("OUT_DIR").unwrap());

    // QML files: everything in qml/, a few of them singletons.
    let qml: Vec<QmlFile> = sorted_files("qml", "qml")
        .into_iter()
        .map(|p| {
            let singleton = SINGLETONS.iter().any(|s| p.ends_with(s));
            println!("cargo::rerun-if-changed={}", p.display());
            QmlFile::from(p).singleton(singleton)
        })
        .collect();
    println!("cargo::rerun-if-changed=qml");

    // Shaders: baked to .qsb at build time so nothing compiles at runtime.
    let qsb = qsb();
    let shader_out = out_dir.join("shaders");
    std::fs::create_dir_all(&shader_out).unwrap();
    let mut resources = QResource::new();
    println!("cargo::rerun-if-changed=shaders");
    // Progress styles, card looks and shapes are bodies sharing their folder's
    // prelude.glsl: glue each to it, as shaders/<folder>-<name>.frag.
    let mut sources = sorted_files("shaders", "frag");
    for family in ["progress", "card", "shape"] {
        let dir = format!("shaders/{family}");
        let prelude_path = Path::new(&dir).join("prelude.glsl");
        println!("cargo::rerun-if-changed={}", prelude_path.display());
        println!("cargo::rerun-if-changed={dir}");
        let prelude =
            std::fs::read_to_string(&prelude_path).unwrap_or_else(|e| panic!("{}: {e}", prelude_path.display()));
        for body in sorted_files(&dir, "frag") {
            println!("cargo::rerun-if-changed={}", body.display());
            let name = format!("{family}-{}", body.file_name().unwrap().to_string_lossy());
            let glued = shader_out.join(&name);
            let text = std::fs::read_to_string(&body).unwrap();
            std::fs::write(&glued, format!("{prelude}\n#line 1\n{text}")).unwrap();
            sources.push(glued);
        }
    }
    for src in sources {
        println!("cargo::rerun-if-changed={}", src.display());
        let name = src.file_name().unwrap().to_string_lossy().to_string();
        let dst = shader_out.join(format!("{name}.qsb"));
        let status = Command::new(&qsb)
            .args(["--glsl", "100 es,120,150", "-O", "-o"])
            .arg(&dst)
            .arg(&src)
            .status()
            .unwrap_or_else(|e| panic!("running {} (install qt6-shadertools): {e}", qsb.display()));
        assert!(status.success(), "qsb failed for {}", src.display());
        resources = resources.file(qt_build_utils::QResourceFile::new(&dst).alias(format!("shaders/{name}.qsb")));
    }

    // Assets: logo, chimes, group symbols.
    for file in ["assets/icons/vaemur.png", "assets/icons/tomado.png", "assets/chime.wav"] {
        resources = resources.file(file);
    }
    for svg in sorted_files("assets/group-icons", "svg") {
        resources = resources.file(svg.to_string_lossy().to_string());
    }
    println!("cargo::rerun-if-changed=assets/group-icons");
    for ogg in sorted_files("assets/sounds", "ogg") {
        resources = resources.file(ogg.to_string_lossy().to_string());
    }
    println!("cargo::rerun-if-changed=assets/sounds");

    let builder = CxxQtBuilder::new_qml_module(QmlModule::new("io.github.budsft.vaemur").qml_files(qml))
        .qt_module("Gui")
        .qt_module("Quick")
        .qt_module("DBus")
        .files(["src/app.rs", "src/native.rs"])
        .cpp_files(["src/native/shim.h", "src/native/tray.h", "src/native/shim.cpp"])
        .qrc_resources(QResources::new().resource(resources));

    // SAFETY: only adds an include path for the hand-written headers.
    let builder = unsafe {
        builder.cc_builder(|cc| {
            cc.include("src/native");
        })
    };
    builder.build();
}
