// Managed desktop prefs: glass effect + lower memory footprint.
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
user_pref("widget.transparent-windows", true);
user_pref("layout.css.backdrop-filter.enabled", true);
user_pref("browser.tabs.unloadOnLowMemory", true);
user_pref("dom.ipc.processCount", 4);
user_pref("dom.ipc.processCount.webIsolated", 2);
user_pref("browser.cache.memory.capacity", 65536);
user_pref("media.memory_cache_max_size", 16384);
user_pref("accessibility.force_disabled", 1);
user_pref("browser.sessionstore.interval", 300000);

// Restore previous windows/tabs on restart (needed for autoconfig reload)
user_pref("browser.startup.page", 3);
user_pref("browser.sessionstore.resume_from_crash", true);
user_pref("browser.sessionstore.restore_pinned_tabs_on_demand", false);
// Native desktop notifications (system daemon + browser notifications/downloads)
user_pref("alerts.useSystemBackend", true);
user_pref("dom.webnotifications.enabled", true);
user_pref("dom.webnotifications.serviceworker.enabled", true);
user_pref("browser.download.useDownloadDir", true);
user_pref("browser.download.alwaysOpenPanel", false);
user_pref("browser.download.manager.focusWhenStarting", false);
user_pref("browser.download.manager.showWhenStarting", false);

// Additional memory/CPU efficiency tuning (applied on next Firefox restart).
user_pref("dom.ipc.processPrelaunch.enabled", false);
user_pref("dom.ipc.keepProcessesAlive.web", 1);
user_pref("dom.ipc.keepProcessesAlive.extensions", 0);
user_pref("dom.ipc.keepProcessesAlive.socket", 0);
user_pref("browser.cache.memory.max_entry_size", 5120);
user_pref("browser.cache.disk.capacity", 524288);
user_pref("browser.cache.disk.smart_size.enabled", false);
user_pref("browser.sessionstore.max_tabs_undo", 5);
user_pref("browser.sessionstore.max_windows_undo", 2);
user_pref("browser.tabs.min_inactive_tabs_for_menu", 5);
user_pref("dom.ipc.reuse_parent_app", false);

// Keep Firefox off the Fedora start page on new windows / fresh sessions.
user_pref("browser.startup.homepage", "about:newtab");
user_pref("browser.startup.homepage_override_url", "");
user_pref("browser.startup.homepage_override.mstone", "ignore");
user_pref("browser.newtabpage.pinned", "[]");
