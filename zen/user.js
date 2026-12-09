// Enable userChrome.css / userContent.css (required by omarchy-zen-sync & zen-polish)
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

// Strictly opaque UI — disable acrylic blur and window transparency everywhere
user_pref("zen.theme.acrylic-urlbar", false);
user_pref("zen.theme.acrylic-sidebar", false);
user_pref("zen.widget.linux.transparency", false);

// Crisp framing aligned with Hyprland (rounding=8, gaps_in=5)
user_pref("zen.theme.border-radius", 8);
user_pref("zen.theme.content-element-separation", 6);

// Visual polish
user_pref("zen.theme.styled-status-panel", true);
user_pref("zen.theme.essentials-favicon-bg", true);
user_pref("zen.theme.hide-tab-throbber", true);
user_pref("zen.startup.smooth-scroll-in-tabs", true);
user_pref("zen.view.compact.animate-sidebar", true);
user_pref("zen.urlbar.show-domain-only-in-sidebar", true);

// Open the Omarchy startpage instead of Zen's blank empty canvas / new-tab override,
// while restoring previous windows and tabs across browser restarts / reboots
user_pref("browser.startup.page", 3);
user_pref("zen.urlbar.replace-newtab", false);
user_pref("zen.workspaces.open-new-tab-if-last-unpinned-tab-is-closed", true);

// Allow Zen's local unpacked startpage extension (omarchy-startpage@zen.local)
user_pref("xpinstall.signatures.required", false);
user_pref("extensions.autoDisableScopes", 0);

// Always ask where to save files before downloading; default directory (~/junk) is set by apply.py
user_pref("browser.download.useDownloadDir", false);
user_pref("browser.download.folderList", 2);
user_pref("browser.download.lastDir.savePerSite", false);
