mod app;
mod background;
mod localtime;
mod model;
mod native;
mod store;

use cxx_qt_lib::{QCoreApplication, QGuiApplication, QQmlApplicationEngine, QString, QUrl};

const USAGE: &str = "Usage: vaemur [--hidden] [--view mini|compact|regular|focus]

  --hidden        keep running timers going in the background, no window
  --view <mode>   open in the given view mode
  --version       print the version
  --help          print this help";

/// Applies Settings › Interface size through `QT_SCALE_FACTOR`, which Qt
/// reads only when the application starts (Settings offers a restart). Its
/// 100% is `BASE_INTERFACE_SCALE`. A
/// factor the user set in the environment wins. Vaemur re-executes itself
/// (into the background and back, or to restart), keeping its environment,
/// so the factor it set is also kept in `VAEMUR_SCALE_FACTOR` and replaced
/// on each start.
fn apply_interface_size() {
    const OURS: &str = "VAEMUR_SCALE_FACTOR";
    let current = std::env::var_os("QT_SCALE_FACTOR");
    if current.is_some() && current != std::env::var_os(OURS) {
        return;
    }
    let percent = store::interface_size(&store::default_path());
    let scale = model::BASE_INTERFACE_SCALE * f64::from(percent) / 100.0;
    // SAFETY: no other threads exist yet.
    unsafe {
        if (scale - 1.0).abs() < 1e-6 {
            std::env::remove_var("QT_SCALE_FACTOR");
            std::env::remove_var(OURS);
        } else {
            // Rounded, so 1.2 × 90% is "1.08" and not "1.0800000000000003".
            let factor = ((scale * 1000.0).round() / 1000.0).to_string();
            std::env::set_var("QT_SCALE_FACTOR", &factor);
            std::env::set_var(OURS, &factor);
        }
    }
}

fn main() {
    let mut hidden = false;
    let mut view = String::new();
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "--hidden" | "--background" => hidden = true,
            "--mini" => view = "mini".into(),
            "--view" => view = args.next().unwrap_or_default(),
            "--version" | "-v" => {
                println!("vaemur {}", env!("CARGO_PKG_VERSION"));
                return;
            }
            "--help" | "-h" => {
                println!("{USAGE}");
                return;
            }
            // Qt's own options (-platform, -style, ...) pass through.
            _ => {}
        }
    }

    if hidden {
        // Background mode: no window, no QML engine; just the timers, the
        // tray icon and notifications. Activating it opens the window.
        let mut app = QCoreApplication::new();
        if let Some(mut a) = app.as_mut() {
            a.as_mut().set_application_name(&QString::from("vaemur"));
            a.as_mut().set_organization_name(&QString::from("vaemur"));
            a.as_mut()
                .set_application_version(&QString::from(env!("CARGO_PKG_VERSION")));
        }
        let code = native::ffi::run_background();
        drop(app);
        std::process::exit(code);
    }

    // The Breeze Qt Quick style looks native on Plasma and, unlike the
    // desktop style, does not pull in QtWidgets.
    if std::env::var_os("QT_QUICK_CONTROLS_STYLE").is_none() {
        // SAFETY: no other threads exist yet.
        unsafe { std::env::set_var("QT_QUICK_CONTROLS_STYLE", "org.kde.breeze") };
    }

    apply_interface_size();

    let mut app = QGuiApplication::new();
    if let Some(mut a) = app.as_mut() {
        a.as_mut().set_application_name(&QString::from("vaemur"));
        a.as_mut().set_organization_name(&QString::from("vaemur"));
        a.as_mut().set_organization_domain(&QString::from("budsft.github.io"));
        a.as_mut()
            .set_application_version(&QString::from(env!("CARGO_PKG_VERSION")));
        a.as_mut().set_application_display_name(&QString::from("Vaemur"));
    }
    QGuiApplication::set_desktop_file_name(&QString::from("io.github.budsft.vaemur"));

    if !native::ffi::native_init(&QString::from(view.as_str())) {
        // Another instance is running and has been asked to show itself.
        return;
    }

    let mut engine = QQmlApplicationEngine::new();
    if let Some(engine) = engine.as_mut() {
        engine.load(&QUrl::from("qrc:/qt/qml/io/github/budsft/vaemur/qml/Main.qml"));
    }
    let code = app.as_mut().map(|app| app.exec()).unwrap_or(1);
    // Tear down in order (engine before application) before exiting.
    drop(engine);
    drop(app);
    std::process::exit(code);
}
