{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  glib,
  glib-networking,
  gtk3,
  alsa-lib,
  gdk-pixbuf,
  cairo,
  pango,
  dbus,
  libsoup_3,
  webkitgtk_4_1,
  systemdLibs,
  libGL,
  libx11,
  libxtst,
  fontconfig,
}:

let
  runtimeLibraries = [
    glib
    glib-networking
    gtk3
    alsa-lib
    gdk-pixbuf
    cairo
    pango
    dbus
    libsoup_3
    webkitgtk_4_1
    systemdLibs
    libGL
    libx11
    libxtst
    fontconfig
    stdenv.cc.cc.lib
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "spotube";
  version = "6.3.0";

  src = fetchurl {
    url = "https://github.com/team-spotube/spotube/releases/download/v${finalAttrs.version}/spotube-linux-${finalAttrs.version}-x86_64.tar.xz";
    hash = "sha256-xu3WSps3t6FLcsO5bp3ViOxRcmcFI4vHevhLFoUw458=";
  };

  sourceRoot = "spotube-linux-${finalAttrs.version}-x86_64";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = runtimeLibraries;

  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/spotube $out/share
    cp -r app/. $out/lib/spotube/
    cp -r share/. $out/share/
    install -Dm644 LICENSE $out/share/licenses/spotube/LICENSE

    runHook postInstall
  '';

  postFixup = ''
    makeWrapper $out/lib/spotube/spotube $out/bin/spotube \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : "$out/lib/spotube:$out/lib/spotube/lib:${lib.makeLibraryPath runtimeLibraries}"
  '';

  meta = {
    description = "Open source, cross-platform music streaming client using Spotify's data API";
    homepage = "https://github.com/team-spotube/spotube";
    downloadPage = "https://github.com/team-spotube/spotube/releases";
    license = lib.licenses.agpl3Plus;
    mainProgram = "spotube";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
