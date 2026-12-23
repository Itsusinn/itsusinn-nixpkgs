{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  buildFHSEnv,
  makeDesktopItem,
}:

let
  version = "1.4.320";

  src = fetchurl {
    url = "https://github.com/stablyai/orca/releases/download/v${version}/orca-ide_${version}_amd64.deb";
    hash = "sha256-PMKyd7Dt+QQuJoaALy3pYv981jS24QNvAfEkLTqpKGY=";
  };

  orca-unwrapped = stdenv.mkDerivation {
    pname = "orca-ide-unwrapped";
    inherit version src;

    nativeBuildInputs = [ dpkg ];

    unpackPhase = ''
      runHook preUnpack
      dpkg --fsys-tarfile "$src" | tar --extract --no-same-permissions
      runHook postUnpack
    '';

    dontBuild = true;
    dontFixup = true;
    dontPatchShebangs = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/opt" "$out/share"
      cp -a opt/Orca "$out/opt/"
      cp -a usr/share/. "$out/share/"
      runHook postInstall
    '';

    meta = {
      description = "Orca IDE unpacked Debian package";
      homepage = "https://github.com/stablyai/orca";
      license = lib.licenses.mit;
      platforms = [ "x86_64-linux" ];
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    };
  };

  desktopItem = makeDesktopItem {
    name = "orca-ide";
    desktopName = "Orca";
    genericName = "IDE";
    comment = "Next-gen IDE for parallel agentic development";
    exec = "orca-ide %U";
    icon = "orca-ide";
    terminal = false;
    categories = [
      "Development"
      "IDE"
    ];
    keywords = [
      "IDE"
      "agent"
      "agents"
      "AI"
      "coding"
      "terminal"
      "git"
      "worktree"
    ];
    mimeTypes = [ "x-scheme-handler/orca" ];
    startupWMClass = "orca-ide";
  };
in
buildFHSEnv {
  pname = "orca-ide";
  inherit version;

  profile = ''
    export GI_TYPELIB_PATH="/usr/lib/girepository-1.0:/usr/lib64/girepository-1.0''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
  '';

  targetPkgs = pkgs: with pkgs; [
    orca-unwrapped
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gobject-introspection
    gtk3
    libappindicator-gtk3
    libdrm
    libgbm
    libGL
    libnotify
    libpulseaudio
    libsecret
    libuuid
    libx11
    libxcb
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxkbcommon
    libxrandr
    libxrender
    libxscrnsaver
    libxtst
    nspr
    nss
    pango
    pipewire
    (python3.withPackages (ps: with ps; [ pygobject3 ]))
    systemd
    vulkan-loader
    wayland
    xclip
    xdg-utils
    xdotool
    xvfb
  ];

  runScript = "/opt/Orca/orca-ide --disable-setuid-sandbox";

  extraInstallCommands = ''
    install -Dm644 ${desktopItem}/share/applications/orca-ide.desktop \
      "$out/share/applications/orca-ide.desktop"
    substituteInPlace "$out/share/applications/orca-ide.desktop" \
      --replace-fail "Exec=orca-ide" "Exec=$out/bin/orca-ide"
    mkdir -p "$out/share/icons"
    cp -r "${orca-unwrapped}/share/icons/hicolor" "$out/share/icons/"
  '';

  meta = {
    description = "Next-gen IDE for parallel agentic development";
    homepage = "https://github.com/stablyai/orca";
    changelog = "https://github.com/stablyai/orca/releases/tag/v${version}";
    license = lib.licenses.mit;
    mainProgram = "orca-ide";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
