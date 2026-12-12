{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  imagemagick,
  buildFHSEnv,
  makeDesktopItem,
  writeShellScript,
}:
let
  source = lib.importJSON ./source.json;
  meta = {
    description = "Official Albion Online launcher, which installs and patches the game in your home folder";
    homepage = "https://albiononline.com";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "albion-online";
  };

  installer = stdenvNoCC.mkDerivation {
    pname = "albion-online-launcher";
    inherit (source) version;
    inherit meta;

    src = fetchurl {
      url = "https://live.albiononline.com/autoupdate/launcher-linux-setup-${source.version}";
      inherit (source) hash;
    };

    nativeBuildInputs = [
      unzip
      imagemagick
    ];

    dontUnpack = true;

    # The installer is an ELF stub with a zip appended; unzip warns about the prefix.
    installPhase = ''
      runHook preInstall
      unzip -qq "$src" 'data/*' -d extracted || [[ $? -eq 1 ]]
      mkdir -p "$out/share/icons/hicolor/256x256/apps"
      cp -r extracted/data/launcher "$out/launcher"
      chmod +x "$out"/launcher/{Albion-Online,QtWebEngineProcess,xdelta3}
      magick extracted/data/AlbionOnline.xpm -resize 256x256 \
        "$out/share/icons/hicolor/256x256/apps/albion-online.png"
      runHook postInstall
    '';

    dontFixup = true;
  };

  desktopItem = makeDesktopItem {
    name = "albion-online";
    desktopName = "Albion Online";
    exec = "albion-online";
    icon = "albion-online";
    categories = [
      "Game"
      "RolePlaying"
    ];
  };

  # The launcher updates itself and downloads the game next to its own folder,
  # so it runs from a writable copy that is refreshed only when Nix has a newer one.
  start = writeShellScript "albion-online-start" ''
    set -euo pipefail
    root="''${XDG_DATA_HOME:-$HOME/.local/share}/albion-online"
    bundled=$(< ${installer}/launcher/version.txt)
    installed=""
    if [[ -f "$root/launcher/version.txt" ]]; then
      installed=$(< "$root/launcher/version.txt")
    fi
    newest=$(printf '%s\n%s\n' "$bundled" "$installed" | sort --version-sort | tail -n 1)
    if [[ -z "$installed" || ( "$newest" == "$bundled" && "$installed" != "$bundled" ) ]]; then
      mkdir -p "$root"
      rm -rf "$root/launcher"
      cp -r ${installer}/launcher "$root/launcher"
      chmod -R u+w "$root/launcher"
    fi

    # The official script forces software rendering outside SteamOS, which reaches the game.
    unset LIBGL_ALWAYS_SOFTWARE
    # Nix-wrapped Qt apps like Vicinae pass their own Qt paths to programs they start,
    # which makes the launcher's bundled Qt load incompatible plugins and abort.
    unset QT_PLUGIN_PATH QML2_IMPORT_PATH NIXPKGS_QT6_QML_IMPORT_PATH QT_QPA_PLATFORMTHEME LD_LIBRARY_PATH
    # The launcher only ships X11 Qt plugins.
    export QT_QPA_PLATFORM=xcb
    # Chromium's sandbox cannot nest inside the FHS environment's namespace.
    export QTWEBENGINE_DISABLE_SANDBOX=1
    cd "$root/launcher"
    exec ./Albion-Online "$@"
  '';
in
buildFHSEnv {
  pname = "albion-online";
  inherit (source) version;
  inherit meta;

  targetPkgs =
    pkgs: with pkgs; [
      stdenv.cc.cc.lib
      alsa-lib
      dbus
      e2fsprogs
      expat
      fontconfig
      freetype
      glib
      krb5
      libdrm
      libgbm
      libGL
      libgpg-error
      libpulseaudio
      libxkbcommon
      sqlite
      systemd
      vulkan-loader
      zenity
      zlib
      libx11
      libxcb
      libxcursor
      libxext
      libxi
      libxinerama
      libxrandr
      libxrender
    ];

  runScript = start;

  extraInstallCommands = ''
    mkdir -p "$out/share"
    cp -r ${desktopItem}/share/applications "$out/share/"
    cp -r ${installer}/share/icons "$out/share/"
  '';
}
