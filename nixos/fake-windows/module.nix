{ config, lib, ... }:

let
  cfg = config.programs.fake-windows;
in
{
  options.programs.fake-windows = {
    enable = lib.mkEnableOption "伪装成 Windows 设备的网络特征";
  };

  config = lib.mkIf cfg.enable {
    # 让网络栈特征更接近 Windows
    boot.kernel.sysctl = {
      # IPv4
      "net.ipv4.ip_default_ttl" = 128;
      "net.ipv4.tcp_syn_retries" = 5;
      # IPv6
      "net.ipv6.conf.all.hop_limit" = 128;
      "net.ipv6.conf.default.hop_limit" = 128;
    };

    networking.dhcpcd.extraConfig = ''
      vendorclassid "MSFT 5.0"
      msuserclass "MSFT 5.0"
    '';
  };
}
