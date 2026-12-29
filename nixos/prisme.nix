# Prisme desktop environment for NixOS (Hyprland 0.57+ with the Lua configuration, Quickshell).
# Requires nixpkgs-unstable: stable 25.11 has Hyprland 0.52 without Lua configuration.
{ config, lib, pkgs, ... }:

let
  cfg = config.prisme;
  repo = ../.;

  # Files of the login screen and the small system helpers
  greeterFiles = pkgs.stdenvNoCC.mkDerivation {
    pname = "prisme-greeter-files";
    version = "1.0";
    src = repo;
    dontBuild = true;
    nativeBuildInputs = [ pkgs.python3 ];
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/prisme-greeter $out/bin
      cp -r config/quickshell-greeter/. $out/share/prisme-greeter/
      cp config/hypr/screens.lua $out/share/prisme-greeter/
      cp system/usr/local/bin/prisme-greeter $out/bin/greeter-run
      cp system/usr/local/bin/prisme-greeter-session $out/bin/prisme-greeter-session
      cp system/usr/local/bin/prisme-face-pam $out/bin/prisme-face-pam
      cp system/usr/local/bin/prisme-rename-user $out/bin/prisme-rename-user
      chmod +x $out/share/prisme-greeter/sessions.py $out/bin/*
      patchShebangs $out/bin $out/share/prisme-greeter
      runHook postInstall
    '';
  };

  greeterEntry = pkgs.writeShellScriptBin "prisme-greeter-entry" ''
    export PRISME_GREETER_DIR=${greeterFiles}/share/prisme-greeter
    export PRISME_STATE_DIR=/var/lib/prisme-greeter
    export PRISME_CACHE_DIR=/var/cache/prisme-greeter
    export PRISME_GREETER_SESSION=${greeterFiles}/bin/prisme-greeter-session
    export PRISME_FAST_START=/nonexistent
    export PATH=${lib.makeBinPath [
      pkgs.hyprland pkgs.quickshell pkgs.python3 pkgs.coreutils pkgs.gnugrep pkgs.gnused
      pkgs.gawk pkgs.util-linux pkgs.procps pkgs.kbd pkgs.bash pkgs.findutils
    ]}:$PATH
    export XDG_DATA_DIRS=${config.services.displayManager.sessionData.desktops}/share:/run/current-system/sw/share:''${XDG_DATA_DIRS:-}
    exec ${greeterFiles}/bin/greeter-run "$@"
  '';

  mainUser = if cfg.user != null && builtins.hasAttr cfg.user config.users.users then cfg.user else "root";
  mainGroup = if mainUser != "root" then config.users.users.${mainUser}.group else "root";
  faceOpencv = pkgs.python3.withPackages (ps: [ ps.opencv4 ]);
in
{
  options.prisme = {
    enable = lib.mkEnableOption "Prisme desktop environment (Hyprland + Quickshell)";

    user = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "alice";
      description = "Main user: owns the settings shared with the login screen (/var/lib/prisme-greeter).";
    };

    greeter = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the Prisme login screen with greetd.";
    };

    face = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Add OpenCV for the face unlock on the lock screen and the login screen.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.hyprland.enable = true;
    hardware.graphics.enable = true;

    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };
    # The phone volume rule of the DE (WirePlumber)
    environment.etc."wireplumber/wireplumber.conf.d/50-prisme-phone.conf".source =
      ../wireplumber/50-prisme-phone.conf;

    hardware.bluetooth.enable = true;
    hardware.bluetooth.powerOnBoot = true;
    networking.networkmanager.enable = true;
    services.upower.enable = true;
    services.power-profiles-daemon.enable = true;
    security.polkit.enable = true;
    services.gvfs.enable = true;
    programs.zsh.enable = true;
    programs.zsh.autosuggestions.enable = true;
    programs.zsh.syntaxHighlighting.enable = true;

    xdg.portal = {
      enable = true;
      configPackages = [ pkgs.xdg-desktop-portal-hyprland pkgs.xdg-desktop-portal-gtk ];
    };

    fonts.packages = with pkgs; [
      fira-sans fira-code nerd-fonts.fira-code nerd-fonts.jetbrains-mono
      font-awesome noto-fonts noto-fonts-cjk-sans noto-fonts-color-emoji
    ];

    environment.systemPackages = with pkgs; [
      quickshell kitty greetd git
      xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
      xdg-utils xdg-user-dirs
      grim slurp wl-clipboard cliphist wtype hyprsunset
      jq libnotify imagemagick ffmpeg poppler-utils p7zip libarchive
      brightnessctl playerctl
      papirus-icon-theme
      eza fzf fastfetch nano fuse3
      gnome-keyring polkit_gnome glib
      (if cfg.face then faceOpencv else python3)
      greeterFiles
    ];

    environment.sessionVariables = {
      PRISME_RENAME_USER = "${greeterFiles}/bin/prisme-rename-user";
      NIXOS_OZONE_WL = "1";
    };

    # Tablet switch and battery charge limit rules of the DE
    services.udev.extraRules = ''
      ${builtins.readFile ../system/etc/udev/rules.d/70-tablet-switch.rules}
      ${builtins.readFile ../system/etc/udev/rules.d/71-battery-charge-limit.rules}
    '';

    # Login screen
    services.greetd = lib.mkIf cfg.greeter {
      enable = true;
      greeterManagesPlymouth = true;
      settings.default_session = {
        command = "${greeterEntry}/bin/prisme-greeter-entry";
        user = "greeter";
      };
    };
    users.users.greeter.extraGroups = lib.mkIf cfg.greeter [ "video" "render" "input" ];
    systemd.tmpfiles.rules = lib.optionals cfg.greeter ([
      "d /var/lib/prisme-greeter 0755 ${mainUser} ${mainGroup} -"
      "d /var/lib/prisme-greeter/i18n 0755 ${mainUser} ${mainGroup} -"
      "d /var/cache/prisme-greeter 0700 greeter greeter -"
    ] ++ lib.optional (cfg.user != null)
      "f /var/lib/prisme-greeter/last-user 0644 ${mainUser} ${mainGroup} - ${cfg.user}");

    # Face unlock on the login screen (same helper as on Arch)
    security.pam.services.greetd.rules.auth.prisme-face = lib.mkIf cfg.greeter {
      order = lib.mkDefault 10;
      control = "sufficient";
      modulePath = "${pkgs.pam}/lib/security/pam_exec.so";
      args = [ "quiet" "${greeterFiles}/bin/prisme-face-pam" ];
    };

    # Account rename queued from the settings, applied before the login screen
    systemd.services.prisme-rename-user = lib.mkIf cfg.greeter {
      description = "Prisme: rename the user account queued from the settings";
      wantedBy = [ "multi-user.target" ];
      before = [ "display-manager.service" "greetd.service" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${greeterFiles}/bin/prisme-rename-user apply";
      };
    };
  };
}
