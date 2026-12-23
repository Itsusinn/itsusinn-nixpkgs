{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  python3,
  autoPatchelfHook,
  addDriverRunpath,
  gtk3,
  dbus,
  fontconfig,
  gst_all_1,
  libdrm,
  libepoxy,
  libglvnd,
  libpulseaudio,
  libva,
  libx11,
  libxcb,
  libxcursor,
  libxfixes,
  libxi,
  libxkbcommon,
  libxtst,
  libayatana-appindicator,
  wayland,
  xdotool,
  zlib,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "rustdesk-drm";
  version = "1.5.5";

  src = fetchurl {
    url = "https://github.com/rustdesk/rustdesk/releases/download/${finalAttrs.version}/rustdesk-${finalAttrs.version}-x86_64.deb";
    hash = "sha256-NRrYThAELgYRcCh+9TMsn9jSyKQVlkQeof77xFL08m8=";
  };

  nativeBuildInputs = [ dpkg python3 autoPatchelfHook ];
  buildInputs = [
    stdenv.cc.cc.lib
    gtk3
    dbus
    fontconfig
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    libdrm
    libepoxy
    libpulseaudio
    libx11
    libxcb
    libxfixes
    libxkbcommon
    libxtst
    wayland
    zlib
  ];

  unpackPhase = "dpkg-deb -x $src .";
  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/share
    cp -r usr/share/{applications,icons,rustdesk} $out/share/
    cp -r usr/lib $out/
    # Flutter resolves data/flutter_assets relative to argv[0]. A symlink in bin/
    # makes GUI launches search under bin/ and abort with an invalid VM snapshot.
    cat > $out/bin/rustdesk <<EOF
    #!${stdenv.shell}
    cd $out/share/rustdesk
    exec $out/share/rustdesk/rustdesk "\$@"
    EOF
    chmod +x $out/bin/rustdesk

    # root 进程只接受固定的绝对路径。等长替换 Rust 字符串，由 NixOS environment.etc 提供链接。
    python3 - "$out/share/rustdesk/lib/librustdesk.so" <<'PYTHON'
    import pathlib, sys
    path = pathlib.Path(sys.argv[1])
    data = path.read_bytes()
    old = b"/usr/lib/rustdesk/libdrmtap.so.0"
    new = b"/etc/rustdesk/lib/libdrmtap.so.0"
    assert len(old) == len(new) and data.count(old) == 1
    path.write_bytes(data.replace(old, new))
    PYTHON
    runHook postInstall
  '';

  # --server 是由服务直接启动的，dlopen 依赖要写入库自身的 RUNPATH。
  appendRunpaths = [
    "${placeholder "out"}/lib/rustdesk"
    "${addDriverRunpath.driverLink}/lib"
    (lib.makeLibraryPath [
      libglvnd
      libayatana-appindicator
      libva
      libxcursor
      libxi
      xdotool
    ])
  ];

  meta = {
    description = "RustDesk remote desktop with DRM/KMS capture";
    homepage = "https://rustdesk.com";
    license = lib.licenses.agpl3Only;
    mainProgram = "rustdesk";
    platforms = [ "x86_64-linux" ];
  };
})
