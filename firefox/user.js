// Ringo's Firefox look (chrome/userChrome.css). Firefox applies these at every start, over what the settings page changed.
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
user_pref("svg.context-properties.content.enabled", true); // the theme's icons take the text's colour
user_pref("browser.tabs.allow_transparent_browser", true); // translucency on empty pages
user_pref("browser.uidensity", 0);

// tabs in the sidebar; "always-show" because Firefox starts without its tabs in "hide-sidebar"
user_pref("sidebar.revamp", true);
user_pref("sidebar.verticalTabs", true);
user_pref("sidebar.visibility", "always-show");
user_pref("sidebar.main.tools", "history,bookmarks");
user_pref("sidebar.animation.enabled", false); // it tears the sidebar apart while it hides; the theme slides it
user_pref("sidebar.verticalTabs.dragToPinPromo.dismissed", true);

// the buttons are in the sidebar, so nothing is left for a bar above the page
user_pref("browser.toolbars.bookmarks.visibility", "never");
