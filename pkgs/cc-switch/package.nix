{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  makeWrapper,
  autoPatchelfHook,
  patchelf,
  gsettings-desktop-schemas,
  webkitgtk_4_1,
  glib-networking,
  gtk3,
  gdk-pixbuf,
  glib,
  pango,
  cairo,
  atk,
  at-spi2-atk,
  harfbuzz,
  libepoxy,
  libxkbcommon,
  mesa,
  nss,
  nspr,
  fontconfig,
  freetype,
  libdrm,
  libsoup_3,
  libayatana-appindicator,
  openssl,
  xz,
  wayland,
}:

let
  gsettingsSchemaPath = lib.concatStringsSep ":" [
    "${gsettings-desktop-schemas}/share/gsettings-schemas/${gsettings-desktop-schemas.name}"
    "${gtk3}/share/gsettings-schemas/${gtk3.name}"
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "cc-switch";
  version = "4.0.60";

  src = fetchurl {
    url = "https://github.com/farion1231/cc-switch/releases/download/v${finalAttrs.version}/CC-Switch-v${finalAttrs.version}-Linux-x86_64.deb";
    hash = "sha256-0/79argH5VuhvhE209nTVjCfKMobZTtGAEbiOsDRnwI=";
  };

  nativeBuildInputs = [
    dpkg
    makeWrapper
    autoPatchelfHook
    patchelf
  ];

  buildInputs = finalAttrs.runtimeLibraries;

  # 用 Nix 原生 WebKitGTK 运行库重打包官方 .deb，规避 AppImage 在
  # NixOS + KDE Wayland 下的白屏 / 缩放异常问题。
  runtimeLibraries = [
    webkitgtk_4_1
    glib-networking
    gtk3
    gdk-pixbuf
    glib
    pango
    cairo
    atk
    at-spi2-atk
    harfbuzz
    libepoxy
    libxkbcommon
    mesa
    nss
    nspr
    fontconfig
    freetype
    libdrm
    libsoup_3
    libayatana-appindicator
    openssl
    xz
    wayland
  ];

  unpackPhase = "dpkg-deb -x $src .";

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    cp -r usr/* $out/
    mv $out/bin/cc-switch $out/bin/cc-switch-real

    makeWrapper $out/bin/cc-switch-real $out/bin/cc-switch \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath finalAttrs.runtimeLibraries} \
      --prefix XDG_DATA_DIRS : ${gsettingsSchemaPath} \
      --prefix GSETTINGS_SCHEMA_DIR : ${gsettingsSchemaPath} \
      --prefix GIO_EXTRA_MODULES : ${glib-networking}/lib/gio/modules

    runHook postInstall
  '';

  meta = {
    description = "All-in-one assistant for Claude Code, Codex, OpenCode, Gemini CLI and other AI coding agents";
    homepage = "https://ccswitch.io";
    downloadPage = "https://github.com/farion1231/cc-switch/releases";
    changelog = "https://github.com/farion1231/cc-switch/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "cc-switch";
    platforms = [ "x86_64-linux" ];
  };
})
