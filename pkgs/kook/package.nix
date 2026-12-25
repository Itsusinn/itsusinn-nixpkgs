{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  patchelf,
  alsa-lib,
  at-spi2-core,
  atk,
  at-spi2-atk,
  cairo,
  cups,
  dbus,
  expat,
  gdk-pixbuf,
  glib,
  gtk3,
  libGL,
  libnotify,
  libpulseaudio,
  libsecret,
  libuuid,
  libxcb,
  libX11,
  libXcomposite,
  libXdamage,
  libXext,
  libXfixes,
  libXrandr,
  libXScrnSaver,
  libXtst,
  libxkbcommon,
  libgbm,
  libdrm,
  mesa,
  nspr,
  nss,
  pango,
  systemdLibs,
  xdg-utils,
  xprop,
}:

let
  version = "0.0.14";
  # 社区移植层（kanniganfan/kook-linux）套壳的官方 PC 客户端版本与 Electron 版本
  officialClientVersion = "0.112.0";
  electronVersion = "36.7.4";

  # 运行期 (dlopen) 或 Electron/Chromium 需要的原生库
  runtimeLibraries = [
    alsa-lib
    at-spi2-core
    atk
    at-spi2-atk
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    glib
    gtk3
    libGL
    libdrm
    libgbm
    libnotify
    libpulseaudio
    libsecret
    libuuid
    libxcb
    libX11
    libXcomposite
    libXdamage
    libXext
    libXfixes
    libXrandr
    libXScrnSaver
    libXtst
    libxkbcommon
    mesa
    nspr
    nss
    pango
    systemdLibs
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "kook";
  inherit version;

  src = fetchurl {
    url = "https://github.com/kanniganfan/kook-linux/releases/download/v${finalAttrs.version}/kook_${finalAttrs.version}_amd64.deb";
    hash = "sha256-9bCZH72Wqzrq+b0/bkgSGcoA/5ktM17d3M1ypCtdj4c=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
    patchelf
  ];

  buildInputs = runtimeLibraries;

  dontWrapGApps = true;

  unpackPhase = "dpkg-deb -x $src .";

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    mv opt $out/opt
    mv usr/share $out/share

    substituteInPlace $out/share/applications/kook-linux.desktop \
      --replace-fail "Exec=/opt/KOOK/kook-linux %U" "Exec=kook-linux %U" \
      --replace-fail "Comment=KOOK 官方 Windows 客户端的 Linux 原生移植版，基于 Electron 36，直接运行官方客户端本体，不使用第三方网页套壳。" \
        "Comment=KOOK Linux 社区原生移植版（kanniganfan/kook-linux ${finalAttrs.version}），内置官方 PC 客户端 ${officialClientVersion} 与 Electron ${electronVersion}"

    # 启动脚本会自动追加 --gtk-version=3、Wayland 的 --ozone-platform 与 --no-sandbox。
    # Nix store 中 chrome-sandbox 无法设置 SUID，因此会走 --no-sandbox 路径。
    makeWrapper $out/opt/KOOK/kook-linux $out/bin/kook-linux \
      --prefix PATH : ${lib.makeBinPath [ dbus glib xdg-utils xprop ]} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ libnotify libpulseaudio libsecret ]} \
      "''${gappsWrapperArgs[@]}"

    runHook postInstall
  '';

  meta = {
    description = "KOOK Linux community native port (bundled official client ${officialClientVersion}, Electron ${electronVersion})";
    longDescription = ''
      KOOK 的 Linux 社区原生移植版（kanniganfan/kook-linux ${finalAttrs.version}）。
      本项目不是 KOOK 官方 Linux 客户端；它直接运行官方 Windows 客户端
      ${officialClientVersion} 的 app.asar / webapp / preload，并以 Electron
      ${electronVersion} 与 Linux 适配层替换 Windows 专属能力，支持语音、屏幕分享与
      X11/Wayland。官方客户端及其资源版权归其所有者，移植层采用 MIT 许可。
    '';
    homepage = "https://github.com/kanniganfan/kook-linux";
    downloadPage = "https://github.com/kanniganfan/kook-linux/releases/tag/v${finalAttrs.version}";
    changelog = "https://github.com/kanniganfan/kook-linux/releases/tag/v${finalAttrs.version}";
    # 移植层为 MIT，但内置的官方 KOOK 客户端为专有软件
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "kook-linux";
    platforms = [ "x86_64-linux" ];
  };
})
