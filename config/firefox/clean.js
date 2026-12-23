// default profile: forget everything on close. Sets every pref keep.js sets, so
// values keep.js left in prefs.js are overridden rather than inherited.
user_pref("browser.startup.page", 0);
user_pref("privacy.sanitize.sanitizeOnShutdown", true);
user_pref("privacy.clearOnShutdown_v2.cookiesAndStorage", true);
user_pref("privacy.clearOnShutdown.cookies", true);
user_pref("privacy.clearOnShutdown_v2.cache", true);
user_pref("privacy.clearOnShutdown_v2.formdata", true);
user_pref("privacy.clearOnShutdown_v2.browsingHistoryAndDownloads", true);
user_pref("privacy.clearOnShutdown_v2.historyFormDataAndDownloads", true);
user_pref("privacy.clearOnShutdown_v2.downloads", true);
// Windows: each profile gets its own taskbar group (ignored on Linux).
user_pref("taskbar.grouping.useprofile", true);
