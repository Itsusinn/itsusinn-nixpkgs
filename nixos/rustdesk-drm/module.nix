{ config, lib, pkgs, ... }:

let
  cfg = config.services.rustdesk-drm;
  user = config.users.users.${cfg.user};
in
{
  options.services.rustdesk-drm = {
    enable = lib.mkEnableOption "RustDesk 无人值守服务及 DRM 抓屏支持";
    package = lib.mkPackageOption pkgs "rustdesk-drm" { };
    user = lib.mkOption {
      type = lib.types.str;
      description = "提供 RustDesk 桌面配置的本地用户，服务启动时会同步其服务器和密码设置。";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    # root 服务只从受信任的固定路径加载 DRM 抓屏库。
    environment.etc."rustdesk/lib/libdrmtap.so.0".source =
      "${cfg.package}/lib/rustdesk/libdrmtap.so.0";

    # RustDesk 远程桌面服务（无人值守）
    systemd.services.rustdesk = {
      description = "RustDesk remote desktop service";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" "systemd-user-sessions.service" ];
      requires = [ "network.target" ];

      # 桌面内的 RustDesk 把服务器/中继、固定密码和选项写在用户目录；
      # 登录前运行的 root 服务需要读取 /root/.config/rustdesk，启动前同步一份过去。
      preStart = ''
        umask 077
        dir=${lib.escapeShellArg "${user.home}/.config/rustdesk"}
        runAsDesktopUser() {
          ${pkgs.util-linux}/bin/setpriv --reuid=${lib.escapeShellArg cfg.user} --regid=${lib.escapeShellArg user.group} --init-groups -- "$@"
        }

        # 用户会话的 --server 也会读取此选项。保留 GUI 中的中继和密码设置。
        runAsDesktopUser mkdir -p "$dir"
        opts="$dir/RustDesk2.toml"
        if ! runAsDesktopUser grep -qxF '[options]' "$opts" 2>/dev/null; then
          printf '\n[options]\n' | runAsDesktopUser tee -a "$opts" >/dev/null
        fi
        runAsDesktopUser sed -i -e '/^allow-drm-capture[[:space:]]*=/d' \
          -e "/^\\[options\\]$/a allow-drm-capture = 'Y'" "$opts"

        install -d -m 700 /root/.config/rustdesk
        for f in RustDesk.toml RustDesk2.toml; do
          if runAsDesktopUser test -f "$dir/$f"; then
            runAsDesktopUser cat "$dir/$f" > "/root/.config/rustdesk/$f.tmp"
            mv -f "/root/.config/rustdesk/$f.tmp" "/root/.config/rustdesk/$f"
          fi
        done
      '';

      # --service 会通过 sudo -u 启动当前桌面会话的 --server，并调用 ps/pkill、
      # loginctl、xdotool、xrandr 等工具；NixOS 服务的默认 PATH 不包含这些。
      path = with pkgs; [
        "/run/wrappers" # sudo setuid wrapper
        procps
        gawk
        which
        xrandr
        xdotool
        xdg-utils
        xdg-user-dirs
        util-linux
        glibc.getent
      ];

      serviceConfig = {
        Type = "simple";
        ExecStart = "${cfg.package}/bin/rustdesk --service";
        User = "root";
        Group = "root";
        LimitNOFILE = 100000;
        Environment = [
          "HOME=/root"
          "PULSE_LATENCY_MSEC=60"
          "PIPEWIRE_LATENCY=1024/48000"
        ];
        KillMode = "mixed";
        TimeoutStopSec = 30;
        Restart = "on-failure";
      };
    };
  };
}
