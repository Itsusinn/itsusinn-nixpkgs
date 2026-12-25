{ config, lib, pkgs, ... }:

let
  cfg = config.security.kwallet-autologin;
  dm = config.services.displayManager;
  walletPam = pkgs.kdePackages.kwallet-pam.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./kwallet-autologin.patch ];
  });
in
{
  options.security.kwallet-autologin = {
    enable = lib.mkEnableOption "在 SDDM 自动登录时解锁 KWallet";
    passwordFile = lib.mkOption {
      type = lib.types.pathWith { absolute = true; inStore = false; };
      example = "/run/secrets/kwallet-password";
      description = "仅 root 可读的钱包密码文件路径。密码须在 SDDM 启动前就绪。";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = dm.sddm.enable && dm.autoLogin.enable && dm.autoLogin.user != null;
        message = "security.kwallet-autologin requires SDDM with an automatic login user.";
      }
    ];

    # 仅替换自动登录的 auth 规则，session 仍通过 sddm → login 调用 KDE 原生模块。
    security.pam.services.sddm-autologin.rules.auth.kwallet = lib.mkIf dm.sddm.enable {
      order = config.security.pam.services.sddm-autologin.rules.auth.permit.order + 10;
      control = "optional";
      modulePath = "${walletPam}/lib/security/pam_kwallet5.so";
      args = [ cfg.passwordFile dm.autoLogin.user ];
    };
  };
}
