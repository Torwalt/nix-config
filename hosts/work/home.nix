{
  pkgs,
  inputs,
  pkgs-unstable,
  lib,
  ...
}:

let
  homeDirectory = "/home/ada";
  unstable = with pkgs-unstable; [ codex ];
  aca = pkgs.callPackage ../../modules/aca/derivation.nix { };

  workFe = pkgs.writeShellScriptBin "work-fe" ''
    #!/usr/bin/env bash
    set -euo pipefail

    session="run"
    repo="''${WORK_REPO:-$HOME/repos/scoretech-mono}"

    if ! tmux has-session -t "$session" 2>/dev/null; then
      tmux new-session -d -s "$session" -n fe -c "$repo"
      tmux send-keys -t "$session":fe.0 "nix run .#scoreboard-dev" C-m
      tmux split-window -h -t "$session":fe -c "$repo"
      tmux send-keys -t "$session":fe.1 "nix run .#scorealerts-dev" C-m
      tmux select-pane -t "$session":fe.0
    fi

    if [ -n "''${TMUX-}" ]; then
      exec tmux switch-client -t "$session"
    else
      exec tmux attach -t "$session"
    fi
  '';

  startMonitoringTerminals = pkgs.writeShellScript "start-monitoring-terminals" ''
    set -eu

    ${pkgs.hyprland}/bin/hyprctl dispatch exec \
      '${pkgs.kitty}/bin/kitty --class kitty-lazydocker --title lazydocker ${pkgs.lazydocker}/bin/lazydocker'

    # Dwindle places the next window to the right. Wait for lazydocker to map
    # before starting btop so their left/right order is deterministic.
    attempts=0
    while [ "$attempts" -lt 50 ]; do
      if ${pkgs.hyprland}/bin/hyprctl clients -j \
        | ${pkgs.jq}/bin/jq -e 'any(.[]; .initialClass == "kitty-lazydocker")' > /dev/null
      then
        break
      fi

      attempts=$((attempts + 1))
      ${pkgs.coreutils}/bin/sleep 0.1
    done

    ${pkgs.hyprland}/bin/hyprctl dispatch exec \
      '${pkgs.kitty}/bin/kitty --class kitty-btop --title btop ${pkgs.btop}/bin/btop'
  '';
in
{
  imports = [
    ../../modules/base.nix
    ../../modules/stylix/default.nix
    ../../modules/stylix/home.nix
    ../../modules/rofi/default.nix
    ../../modules/nap/default.nix
    ../../modules/python/default.nix
    ../../modules/direnv/default.nix
    ../../modules/delve/default.nix
    ../../modules/go/default.nix
    ../../modules/lazydocker/default.nix
    ../../modules/timewarrior/default.nix
    ../../modules/maintenance/default.nix

    ../../modules/nvim/nvim.nix
    ../../modules/ai/default.nix

    ../../modules/cli/all.nix

    ../../modules/shell/shell.nix
    ../../modules/shell/tmux.nix
    ../../modules/shell/ssh.nix

    ../../modules/wm/hyprland

    inputs.nix-colors.homeManagerModules.default
  ];

  wm.hyprland.notification.monitor = "HDMI-A-1";
  wm.hyprland.autostart = {
    firefox = true;
    chromium = true;
  };
  wm.hyprland.tailscale.enable = true;

  home = {
    username = "ada";
    homeDirectory = homeDirectory;

    packages =
      with pkgs;
      [
        # Monitor config
        nwg-displays
        wlr-randr

        libreoffice
        go-task
        pnpm
        binaryen
        temporal-cli
        tailscale
        postgresql
        _1password-cli
        azure-cli
        aca
        pulumi-bin
        git-lfs
        typescript
        docker-credential-helpers
        pgformatter
        iredis
        pre-commit
        cloud-init
        virt-manager
        cloud-utils
        virt-viewer
        cdrkit
        passt
        packer
        openssl
        dbeaver-bin
        nodejs_24
        lazysql
        ncspot
        just
        nushell
        brightnessctl
        workFe
      ]
      ++ unstable;

    sessionVariables = {
      WLR_NO_HARDWARE_CURSORS = 1;
      WORK_REPO = "/home/ada/repos/scoretech-mono";
    };
  };

  dconf.settings = {
    "org/virt-manager/virt-manager/connections" = {
      autoconnect = [ "qemu:///system" ];
      uris = [ "qemu:///system" ];
    };
  };

  programs.zsh.shellAliases = {
    nodejsshell = "nix develop ~/nix-config#nodejs";
    azureclishell = "nix develop ~/nix-config#azurecli";
    runfe = "work-fe";
  };

  programs.nixup = {
    enable = true;
    systemConfiguration = "workSys";
    homeConfiguration = "workHome";
  };

  programs.diskgc.enable = true;

  colorScheme = inputs.nix-colors.colorSchemes.tokyo-city-dark;
  wm.hyprland.waybar.disk.mountPoint = "/";

  wayland.windowManager.hyprland = {
    settings = {
      monitor = [
        "eDP-1,2560x1600@240.00000,0x0,1.0"
        "HDMI-A-1,2560x1440@60,2560x0,1.0"
      ];

      workspace = [
        "1, monitor:HDMI-A-1"
        "3, monitor:HDMI-A-1"
        "4, monitor:HDMI-A-1"
        "5, monitor:HDMI-A-1"
        "6, monitor:HDMI-A-1"
        "7, monitor:HDMI-A-1"
        "8, monitor:HDMI-A-1"
        "0, monitor:HDMI-A-1"

        "2, monitor:eDP-1"
        "9, monitor:eDP-1"
      ];

      windowrule = [
        "workspace 1, match:class ^(kitty)$"
        "workspace 3, match:class ^(firefox)$"
        "workspace 4, match:class ^(chromium-browser)$"
        "workspace 6, match:class ^(org.keepassxc.KeePassXC)$"

        "workspace 2 silent, match:class ^(kitty-lazydocker)$"
        "workspace 2 silent, match:class ^(kitty-btop)$"

        "workspace 9, match:class ^(spotify)$"
      ];

      exec-once = [
        "hyprctl dispatch exec kitty"
        "keepassxc"
        "spotify"

        "${startMonitoringTerminals}"
      ];
    };
  };

}
