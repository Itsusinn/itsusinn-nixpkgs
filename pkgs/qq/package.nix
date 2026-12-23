{
  alsa-lib,
  libuuid,
  cups,
  dpkg,
  cacert,
  curl,
  jq,
  glib,
  libssh2,
  gtk3,
  lib,
  libayatana-appindicator,
  libdrm,
  libgcrypt,
  libkrb5,
  libnotify,
  libgbm,
  libpulseaudio,
  libGL,
  nss,
  libxdamage,
  systemdLibs,
  runCommandLocal,
  stdenv,
  at-spi2-core,
  autoPatchelfHook,
  writeShellScript,
  makeShellWrapper,
  wrapGAppsHook3,
  commandLineArgs ? "",
  disableAutoUpdate ? true,
}:

let
  version = "3.2.36-2026-12-16";
  url = "https://qqdl.gtimg.cn/qqfile/QQNTV2/9.9.38/release/1f13231a/QQ_3.2.36_261216_amd64_01.deb";
  hash = "sha256-aNp9YaB5j3nmV4j7jAdJfhgAlUw7cRDlEKV20hMS9Iw=";

  fetchqq =
    {
      url,
      hash,
    }:
    runCommandLocal (baseNameOf url)
      {
        outputHash = hash;
        outputHashMode = "flat";
        nativeBuildInputs = [
          curl
          jq
          cacert
        ];
      }
      ''
        signedUrl=$(
          curl -fsS --retry 3 -X POST "https://im.qq.com/http2rpc/gotrpc/noauth/trpc.qqntv2.urlsign.UrlSign/GetSign" \
            -H "Content-Type: application/json" \
            -H 'x-oidb: {"uint32_command":"0x9b8e","uint32_service_type":1}' \
            -d "{\"url\":\"${url}\"}" | jq -er '.data.url'
        )
        curl -fL --retry 3 -o "$out" "$signedUrl"
      '';

  pname = "qq";
  src = fetchqq { inherit url hash; };
in
stdenv.mkDerivation {
  inherit pname version src;

  nativeBuildInputs = [
    autoPatchelfHook
    makeShellWrapper
    wrapGAppsHook3
    dpkg
  ];

  buildInputs = [
    alsa-lib
    at-spi2-core
    cups
    glib
    gtk3
    libdrm
    libpulseaudio
    libgcrypt
    libkrb5
    libgbm
    nss
    libxdamage
  ];

  dontWrapGApps = true;

  runtimeDependencies = map lib.getLib [
    systemdLibs
    libkrb5
  ];

  installPhase =
    let
      versionConfigScript = writeShellScript "qq-version-config.sh" ''
        set -e

        if [[ -z "$INTERNAL_VERSION" ]]; then
          echo "INTERNAL_VERSION is not set, skipping version config management"
          exit 0
        fi

        CONFIG_PATH="$HOME/.config/QQ/versions/config.json"
        CONFIG_DIR="$(dirname "$CONFIG_PATH")"

        if [[ ! -f "$CONFIG_PATH" ]]; then
          if [[ ! -d "$CONFIG_DIR" ]]; then
            echo "Creating QQ version config directory at $CONFIG_DIR"
            mkdir -p "$CONFIG_DIR"
          fi
        else
          baseVersion=$(sed -n 's/.*"baseVersion"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$CONFIG_PATH")
          currentVersion=$(sed -n 's/.*"curVersion"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$CONFIG_PATH")

          if [[ "$baseVersion" == "$INTERNAL_VERSION" && "$currentVersion" == "$INTERNAL_VERSION" ]]; then
            echo "Version config file already up to date"

            if [[ -w "$CONFIG_PATH" ]]; then
              echo "Making existing version config file read-only"
              chmod u-w "$CONFIG_PATH"
            fi

            exit 0
          fi

          if [[ ! -w "$CONFIG_PATH" ]]; then
            echo "Making existing version config file writable temporarily"
            chmod u+w "$CONFIG_PATH"
          fi
        fi

        cat > "$CONFIG_PATH" << EOF
        {
          "_comment": "This file is managed by the qq-version-config.sh to disable auto updates, do not edit it manually. Set the `disableAutoUpdate` option to false to disable this behavior.",
          "baseVersion": "$INTERNAL_VERSION",
          "curVersion": "$INTERNAL_VERSION",
          "buildId": "''${INTERNAL_VERSION##*-}"
        }
        EOF

        chmod u-w "$CONFIG_PATH"
      '';
    in
    ''
      runHook preInstall

      mkdir -p $out/bin
      cp -r opt $out/opt
      cp -r usr/share $out/share
      substituteInPlace $out/share/applications/qq.desktop \
        --replace-fail "Exec=/opt/QQ/qq" "Exec=qq" \
        --replace-fail "Icon=/usr/share/icons/hicolor/512x512/apps/qq.png" "Icon=qq"
      makeShellWrapper $out/opt/QQ/qq $out/bin/qq \
        --prefix XDG_DATA_DIRS : "$GSETTINGS_SCHEMAS_PATH" \
        --prefix LD_PRELOAD : "${lib.makeLibraryPath [ libssh2 ]}/libssh2.so.1" \
        --prefix LD_LIBRARY_PATH : "${
          lib.makeLibraryPath [
            libGL
            libuuid
          ]
        }" \
        --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform=wayland --enable-features=WaylandWindowDecorations --enable-wayland-ime=true --wayland-text-input-version=3}}" \
        --add-flags ${lib.escapeShellArg commandLineArgs} \
        "''${gappsWrapperArgs[@]}" ${lib.optionalString disableAutoUpdate ''
          \
          --set INTERNAL_VERSION "$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' $out/opt/QQ/resources/app/package.json)" \
          --run '${versionConfigScript} || true'
        ''}

      rm -r $out/opt/QQ/resources/app/libssh2.so.1

      ln -s ${libayatana-appindicator}/lib/libayatana-appindicator3.so \
        $out/opt/QQ/libappindicator3.so

      ln -s ${libnotify}/lib/libnotify.so \
        $out/opt/QQ/libnotify.so

      runHook postInstall
    '';

  meta = {
    homepage = "https://im.qq.com/index/";
    description = "Messaging app";
    platforms = [ "x86_64-linux" ];
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    maintainers = with lib.maintainers; [
      bot-wxt1221
      fee1-dead
      prince213
      ryan4yin
    ];
  };
}
