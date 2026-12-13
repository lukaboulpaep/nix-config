.pragma library

var wallpapers = [
    {
        id: "magnolia",
        name: "Magnolia",
        prefix: "magnolia-"
    },
    {
        id: "ribbons",
        name: "Paper ribbons",
        prefix: "ribbons-"
    },
    {
        id: "ginkgo",
        name: "Ginkgo",
        prefix: "ginkgo-"
    },
    {
        id: "dunes",
        name: "Dunes",
        prefix: ""
    },
    {
        id: "orbits",
        name: "Orbits",
        prefix: "orbits-"
    },
    {
        id: "facets",
        name: "Facets",
        prefix: "facets-"
    }
];

var defaultWallpaper = "ginkgo";

function wallpaperId(saved) {
    const id = String(saved ?? "").trim();
    return wallpapers.some(wallpaper => wallpaper.id === id) ? id : defaultWallpaper;
}

function colorMode(saved, fallback) {
    const mode = String(saved ?? "").trim();
    return ["light", "dark"].includes(mode) ? mode : fallback;
}

function wallpaperUrl(id, mode) {
    const wallpaper = wallpapers.find(entry => entry.id === wallpaperId(id));
    return "file:///etc/nixos/assets/wallpapers/" + wallpaper.prefix + (mode === "dark" ? "dark" : "light") + ".png";
}

function layoutKey(entry) {
    return entry.variant ? entry.layout + "(" + entry.variant + ")" : entry.layout;
}

function resolve(saved, layouts, defaultMode) {
    const mode = colorMode(saved.mode, defaultMode);
    const layout = String(saved.layout ?? "").trim();
    return {
        mode: mode,
        wallpaper: wallpaperUrl(saved.wallpaper, mode),
        layoutIndex: Math.max(0, layouts.findIndex(entry => layoutKey(entry) === layout))
    };
}
