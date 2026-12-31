// Managed desktop prefs: glass effect + lower memory footprint.
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
user_pref("widget.transparent-windows", true);
user_pref("layout.css.backdrop-filter.enabled", true);
user_pref("browser.tabs.unloadOnLowMemory", true);
user_pref("dom.ipc.processCount", 4);
user_pref("browser.cache.memory.capacity", 65536);
user_pref("accessibility.force_disabled", 1);
user_pref("browser.sessionstore.interval", 300000);

// Restore previous windows/tabs on restart (needed for autoconfig reload)
user_pref("browser.startup.page", 3);
user_pref("browser.sessionstore.resume_from_crash", true);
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

// RAM reduction pass 2 (restart Firefox to apply).
// - One content process per website (still Fission site-isolated between sites).
// - Restore pinned tabs only when clicked (all tabs still preserved).
// - No preallocated/warm spare content processes.
// - Cap decoded-image surface cache and media memory caches; larger media spills to disk-backed cache.
// - Allow tab unloading sooner only when the system actually reports memory pressure.
user_pref("dom.ipc.processCount.webIsolated", 1);
user_pref("browser.sessionstore.restore_pinned_tabs_on_demand", true);
user_pref("browser.tabs.remote.warmup.enabled", false);
user_pref("browser.tabs.remote.warmup.maxTabs", 0);
user_pref("dom.ipc.processPrelaunch.fission.number", 0);
user_pref("dom.ipc.keepProcessesAlive.web", 0);
user_pref("image.mem.surfacecache.max_size_kb", 262144);
user_pref("media.memory_cache_max_size", 32768);
user_pref("media.memory_caches_combined_limit_kb", 524288);
user_pref("browser.tabs.min_inactive_duration_before_unload", 60000);

// Restore the original transparent dark-glass look after Firefox account sign-in.
// Sync had switched the active theme to Firefox Compact Dark and added extension buttons.
user_pref("extensions.activeThemeID", "default-theme@mozilla.org");
user_pref("services.sync.prefs.sync.extensions.activeThemeID", false);
user_pref("services.sync.prefs.sync-seen.extensions.activeThemeID", false);
user_pref("browser.uiCustomization.state", "{\"placements\":{\"widget-overflow-fixed-list\":[],\"unified-extensions-area\":[],\"nav-bar\":[\"sidebar-button\",\"back-button\",\"forward-button\",\"stop-reload-button\",\"customizableui-special-spring1\",\"vertical-spacer\",\"urlbar-container\",\"customizableui-special-spring2\",\"downloads-button\",\"ipprotection-button\",\"fxa-toolbar-menu-button\",\"reset-pbm-toolbar-button\",\"unified-extensions-button\"],\"toolbar-menubar\":[\"menubar-items\"],\"TabsToolbar\":[\"tabbrowser-tabs\",\"new-tab-button\",\"customizableui-special-spring3\",\"alltabs-button\",\"smartwindow-group-tabs-button\",\"ai-window-toggle\"],\"vertical-tabs\":[],\"PersonalToolbar\":[\"import-button\",\"personal-bookmarks\"]},\"seen\":[\"reset-pbm-toolbar-button\",\"ai-window-toggle\",\"smartwindow-group-tabs-button\",\"developer-button\",\"screenshot-button\",\"ipprotection-button\"],\"dirtyAreaCache\":[\"nav-bar\",\"TabsToolbar\",\"vertical-tabs\",\"PersonalToolbar\",\"toolbar-menubar\"],\"currentVersion\":28,\"newElementCount\":3}");

// Option/Alt key must not reveal the legacy top menu bar.
user_pref("ui.key.menuAccessKey", 0);
user_pref("ui.key.menuAccessKeyFocuses", false);

// Never show the Picture-in-Picture / video pop-out toggle or feature.
user_pref("media.videocontrols.picture-in-picture.enabled", false);
user_pref("media.videocontrols.picture-in-picture.video-toggle.enabled", false);
user_pref("media.videocontrols.picture-in-picture.video-toggle.always-show", false);
user_pref("media.videocontrols.picture-in-picture.urlbar-button.enabled", false);
user_pref("media.videocontrols.picture-in-picture.audio-toggle.enabled", false);
user_pref("media.videocontrols.picture-in-picture.enable-when-switching-tabs.enabled", false);
user_pref("services.sync.prefs.sync.media.videocontrols.picture-in-picture.enabled", false);
user_pref("services.sync.prefs.sync.media.videocontrols.picture-in-picture.video-toggle.enabled", false);
user_pref("browser.chrome.toolbar_tips", false);

// Use Asahi Linux VA-API / V4L2 hardware video decoding in Firefox.
user_pref("media.ffmpeg.vaapi.enabled", true);
user_pref("media.hardware-video-decoding.enabled", true);
user_pref("media.hardware-video-decoding.force-enabled", true);
user_pref("gfx.webrender.all", true);
