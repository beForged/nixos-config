# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  config,
  pkgs,
  ...
}:
# list packages installed in system profile tracking unstable branch
let
  # unstableTarball = builtins.fetchTarball "https://github.com/NixOS/nixpkgs-channels/archive/nixos-unstable.tar.gz";
in {
  # nixpkgs.config = {
  #   packageOverrides = pkgs: {
  #     unstable = import unstableTarball {
  #       config = config.nixpkgs.config;
  #     };
  #   };
  # };

  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./selfhost.nix
  ];

  #allow dirty unfree software (like steam)
  nixpkgs.config = {
    allowUnfree = true;
    # cudaSupport = true; # might cause a lot of rebuilding since cachix doesnt have cuda bins
  };

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # select linux kernel
  # use default lts, latest kernel may cause issues w nvidia (add _latest for latest kernel)
  boot.kernelPackages = pkgs.linuxPackages;

  # disk space optimization
  boot.loader.systemd-boot.configurationLimit = 15;

  # nh replaces nixos-rebuild (see rebuild alias) and nix.gc
  programs.nh = {
    enable = true;
    flake = "/home/scarlet/nixos";
    clean = {
      enable = true;
      dates = "monthly";
      extraArgs = "--keep-since 30d";
    };
  };

  nix.settings.auto-optimise-store = true;

  # Set your time zone.
  time.timeZone = "America/New_York";

  # The global useDHCP flag is deprecated, therefore explicitly set to false here.
  # Per-interface useDHCP will be mandatory in the future, so this generated config
  # replicates the default behaviour.
  networking.useDHCP = false;
  networking.interfaces.enp24s0.useDHCP = true;

  networking.nameservers = ["1.1.1.1#one.one.one.one" "1.0.0.1#one.one.one.one"];
  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSSEC = "true";
      Domains = ["~."];
      FallbackDNS = ["1.1.1.1#one.one.one.one" "1.0.0.1#one.one.one.one"];
    };
  };

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  # i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  # };

  security.sudo.extraConfig = ''
    %wheel  ALL=NOPASSWD: /run/current-system/sw/bin/shutdown
  '';
  # mitigations for ca cert issues
  security.pki.caCertificateBlacklist = [
    "Comodo AAA Services root"
  ];

  # user configuration - set password with passwd
  # default shell specification
  users.users.scarlet = {
    shell = pkgs.zsh;
    isNormalUser = true;
    home = "/home/scarlet";
    extraGroups = [
      "wheel"
      "audio"
      "video"
    ];
  };

  #experimental features
  nix.settings.experimental-features = ["nix-command" "flakes"];

  # prebuilt cuda packages, see overlays/pinned.nix
  nix.settings.substituters = ["https://cache.nixos-cuda.org"];
  nix.settings.trusted-public-keys = ["cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="];

  # user packages
  users.users.scarlet.packages = with pkgs; [
    ranger
    glow

    streamlink
    keepassxc

    rustdesk-flutter

    fastfetch
    gotop

    kdePackages.kolourpaint
    # shutter
    foliate
    darktable

    spotify
    yt-dlp
    mpv
    mkvtoolnix
    whisper-cpp-vulkan

    ardour

    rsync
    kdePackages.kdenlive

    # pdfslicer
    zathura

    #steam mods
    # r2modman

    prismlauncher

    obsidian
    anki-bin

    #game
    godot_4

    circumflex

    llama-cpp-cuda # from pinned nixpkgs, see overlays/pinned.nix
  ];

  # shell
  programs.zsh.enable = true;

  services.hister = {
    enable = true;
    settings = {
      app = {
        search_url = "https://google.com/search?q={query}";
        log_level = "info";
      };
      server = {
        address = "127.0.0.1:4433";
        database = "db.sqlite3";
      };
    };
  };

  #steam
  programs.steam.enable = true;
  hardware = {
    graphics.enable = true;
    graphics.enable32Bit = true;
    graphics.extraPackages = [pkgs.nvidia-vaapi-driver];
  };

  # enable hyprland wayland
  # programs.hyprland = {
  #   enable = true;
  #   xwayland.enable = true;
  # };

  programs.niri.enable = true;

  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text = builtins.toJSON {
    rules = [
      {
        pattern = {
          feature = "procname";
          matches = "niri";
        };
        profile = "Limit Free Buffer Pool On Wayland Compositors";
      }
    ];
    profiles = [
      {
        name = "Limit Free Buffer Pool On Wayland Compositors";
        settings = [
          {
            key = "GLVidHeapReuseRatio";
            value = 0;
          }
        ];
      }
    ];
  };

  # no X server / display manager, niri is started from tty1 (see zsh.nix).
  # videoDrivers still selects the nvidia driver for wayland
  services.xserver.videoDrivers = ["nvidia"];

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;

    open = false;
  };

  services.libinput = {
    enable = true;
    mouse.accelProfile = "flat";
  };

  services.debounce-mouse = {
    enable = true;
    # find with: grep HID_NAME /sys/bus/hid/devices/*/uevent

    device = "ZOWIE";
    debounce = 100;
    # rdescSize = 52;
  };

  #disenable sleep and stuff
  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
  };

  # Configure keymap in X11
  # services.xserver.layout = "us";
  # services.xserver.xkbOptions = "eurosign:e";

  fonts.packages = with pkgs; [
    noto-fonts-cjk-sans
    fira-code
    helvetica-neue-lt-std
  ];

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.addons = with pkgs; [
      fcitx5-hangul
      fcitx5-gtk
    ];
  };

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # tailscale enable
  services.tailscale.enable = true;

  services.pulseaudio.enable = false;
  # disable pulseaudio for pipewire - want to fix mic sound
  services.pipewire = {
    enable = true;
    alsa = {
      enable = true;
      support32Bit = true;
    };
    pulse.enable = true;
    jack.enable = true;
  };

  # List packages installed in system profile.
  environment.systemPackages = with pkgs; [
    vim
    pciutils # contains lspci
    psmisc # utils
    dig
    ntfs3g # ntfs mounting
    fuse
    xdg-utils
    ripgrep
    ugrep
    pi-coding-agent

    # nix
    alejandra # linter

    # internet
    wget
    firefox
    google-chrome

    # graphics
    mesa-demos

    ############
    #dev tools #
    ############
    gnumake
    gcc
    racket
    go
    gopls
    jdk11
    python3
    flyctl
    sqlite
    dbeaver-bin
    blender-cuda # from pinned nixpkgs, see overlays/pinned.nix

    # ardour plugins
    lv2
    x42-plugins
    boops

    # sound configuration
    pulseaudio # needed for pactl
    pavucontrol
    ffmpeg
    playerctl
  ];

  xdg.mime.defaultApplications = {
    "application/pdf" = "firefox.desktop";
  };

  fileSystems."/mnt" = {
    device = "UUID=2618B8A018B87083";
    fsType = "ntfs";
    options = ["defaults" "uid=1000" "gid=100" "dmask=022" "fmask=133"];
  };
  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    # defaults to true, which opens 22/2222 on every interface.
    # ssh is only allowed over tailscale, see firewall below.
    openFirewall = false;
    ports = [22 2222];
    settings = {
      PasswordAuthentication = false;
    };
    #  listenAddresses = [
    #    {
    #      addr = "127.0.0.1";
    #      port = 2222;
    #    }
    #    {
    #      addr = "100.111.74.101";
    #      port = 2222;
    #    }
    #  ];
  };

  # Enable the OpenSSH server
  # services.sshd.enable = true;

  # Open ports in the firewall.
  networking.firewall = {
    # 80 for traefik
    interfaces.tailscale0.allowedTCPPorts = [22 80 2222 32400];
    interfaces.enp24s0.allowedTCPPorts = [22];
    # networking.firewall.allowedUDPPorts = [ ... ];
  };
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "21.11"; # Did you read the comment?
}
