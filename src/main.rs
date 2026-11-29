#![cfg_attr(
    all(not(debug_assertions), target_os = "windows"),
    windows_subsystem = "windows"
)]

mod chats;
mod llm;
mod settings;
mod tools;
mod ui;

use adw::prelude::*;
use gtk::{gdk, gio, glib};

const APP_ID: &str = "org.blabberllm.BlabberLLM";

fn main() -> glib::ExitCode {
    let app = adw::Application::builder()
        .application_id(APP_ID)
        .build();

    app.connect_startup(|app| {
        #[cfg(target_os = "macos")]
        configure_macos_fonts();
        settings::AppSettings::load().appearance().apply();
        load_css();
        setup_icon_theme();
        gtk::Window::set_default_icon_name(APP_ID);
        setup_app_actions(app);
    });

    app.connect_activate(|app| {
        if let Some(window) = app.active_window() {
            window.present();
            return;
        }

        let window = ui::build_window(app);
        window.present();
    });

    app.run()
}

#[cfg(target_os = "macos")]
fn configure_macos_fonts() {
    if let Some(settings) = gtk::Settings::default() {
        settings.set_gtk_font_name(Some(".AppleSystemUIFont 13"));
        settings.set_gtk_font_rendering(gtk::FontRendering::Manual);
        settings.set_gtk_xft_antialias(1);
        settings.set_gtk_xft_hinting(0);
        settings.set_gtk_xft_hintstyle(Some("hintnone"));
        settings.set_gtk_xft_rgba(Some("none"));
        settings.set_gtk_hint_font_metrics(false);
    }
}

fn load_css() {
    let provider = gtk::CssProvider::new();
    provider.load_from_string(include_str!("style.css"));

    if let Some(display) = gdk::Display::default() {
        gtk::style_context_add_provider_for_display(
            &display,
            &provider,
            gtk::STYLE_PROVIDER_PRIORITY_APPLICATION,
        );

        #[cfg(target_os = "macos")]
        {
            let macos_provider = gtk::CssProvider::new();
            macos_provider.load_from_string(
                "window, dialog, popover { font-family: \".AppleSystemUIFont\", \"SF Pro Text\", \"Helvetica Neue\", sans-serif; }\n\
                 .markdown-code-body, .tool-output-body, monospace { font-family: \"SF Mono\", \"Menlo\", monospace; }\n",
            );
            gtk::style_context_add_provider_for_display(
                &display,
                &macos_provider,
                gtk::STYLE_PROVIDER_PRIORITY_APPLICATION + 1,
            );
        }
    }
}

fn setup_icon_theme() {
    if let Some(display) = gdk::Display::default() {
        let theme = gtk::IconTheme::for_display(&display);
        #[cfg(target_os = "macos")]
        if let Ok(exe) = std::env::current_exe() {
            if let Some(bundle_icons) = exe
                .parent()
                .and_then(|p| p.parent())
                .map(|contents| contents.join("Resources/share/icons"))
            {
                if bundle_icons.is_dir() {
                    theme.add_search_path(&bundle_icons);
                }
            }
        }
        #[cfg(target_os = "windows")]
        if let Ok(exe) = std::env::current_exe() {
            if let Some(exe_dir) = exe.parent() {
                for candidate in [
                    exe_dir.join("share/icons"),
                    exe_dir.join("../share/icons"),
                ] {
                    if candidate.is_dir() {
                        theme.add_search_path(&candidate);
                    }
                }
            }
        }
        let dev_icons = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("packaging/icons");
        if dev_icons.is_dir() {
            theme.add_search_path(&dev_icons);
        }
    }
}

fn setup_app_actions(app: &adw::Application) {
    let quit_action = gio::ActionEntry::builder("quit")
        .activate(|app: &adw::Application, _, _| app.quit())
        .build();

    app.add_action_entries([quit_action]);
    app.set_accels_for_action("app.quit", &["<Primary>q"]);
    app.set_accels_for_action("win.new-chat", &["<Primary>n"]);
    app.set_accels_for_action("win.preferences", &["<Primary>comma"]);
    app.set_accels_for_action("win.toggle-sidebar", &["F9"]);
}
