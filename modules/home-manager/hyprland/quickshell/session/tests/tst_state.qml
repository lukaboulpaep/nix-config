import QtQuick
import QtTest
import "../SessionState.js" as State

TestCase {
    name: "SessionState"
    readonly property var layouts: [
        {
            layout: "gb",
            variant: ""
        },
        {
            layout: "us",
            variant: "altgr-intl"
        }
    ]

    function test_saved_choices_are_shown() {
        const shown = State.resolve({
            wallpaper: "orbits\n",
            mode: "dark\n",
            layout: "us(altgr-intl)\n"
        }, layouts, "light");
        compare(shown.mode, "dark");
        compare(shown.wallpaper, "file:///etc/nixos/assets/wallpapers/orbits-dark.png");
        compare(shown.layoutIndex, 1);
    }

    function test_missing_files_fall_back_to_defaults() {
        const shown = State.resolve({}, layouts, "light");
        compare(shown.mode, "light");
        compare(shown.wallpaper, "file:///etc/nixos/assets/wallpapers/ginkgo-light.png");
        compare(shown.layoutIndex, 0);
    }

    function test_unknown_values_fall_back_to_defaults() {
        const shown = State.resolve({
            wallpaper: "../../etc/shadow",
            mode: "sepia",
            layout: "fr"
        }, layouts, "dark");
        compare(shown.mode, "dark");
        compare(shown.wallpaper, "file:///etc/nixos/assets/wallpapers/ginkgo-dark.png");
        compare(shown.layoutIndex, 0);
    }

    function test_dunes_has_no_prefix() {
        compare(State.wallpaperUrl("dunes", "light"), "file:///etc/nixos/assets/wallpapers/light.png");
    }
}
