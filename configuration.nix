# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, lib, ... }:
let
   unstable = import <unstable> { config.allowUnfree = true; };
   # Custom SpectreOS Plymouth theme - Step 2: Logo + Progress Bars
   spectreos-plymouth-theme = pkgs.runCommand "spectreos-plymouth-theme" {
     splashImage = builtins.path {
       path = /etc/nixos/assets/logo.png;
       name = "spectreos-logo.png";
     };
     progressBox = builtins.path {
       path = /etc/nixos/assets/progress_box.png;
       name = "progress_box.png";
     };
     progressBar = builtins.path {
       path = /etc/nixos/assets/progress_bar.png;
       name = "progress_bar.png";
     };
   } ''
     mkdir -p $out/share/plymouth/themes/spectreos
     
     # Copy all images
     cp $splashImage $out/share/plymouth/themes/spectreos/logo.png
     cp $progressBox $out/share/plymouth/themes/spectreos/progress_box.png
     cp $progressBar $out/share/plymouth/themes/spectreos/progress_bar.png
     
     # Create theme configuration file
     cat > $out/share/plymouth/themes/spectreos/spectreos.plymouth <<EOF
     [Plymouth Theme]
     Name=SpectreOS
     Description=SpectreOS Boot Splash
     ModuleName=script
     
     [script]
     ImageDir=$out/share/plymouth/themes/spectreos
     ScriptFile=$out/share/plymouth/themes/spectreos/spectreos.script
     EOF
     
     # Create script to display logo and progress bars
     cat > $out/share/plymouth/themes/spectreos/spectreos.script <<'SCRIPT'
     # SpectreOS Plymouth Theme Script
     
     # Set background to black
     Window.SetBackgroundTopColor(0.00, 0.00, 0.00);
     Window.SetBackgroundBottomColor(0.00, 0.00, 0.00);
     
     # Load images and create sprites immediately (at script load time)
     logo.image = Image("logo.png");
     logo.sprite = Sprite(logo.image);
     
     progress_box.image = Image("progress_box.png");
     progress_box.sprite = Sprite(progress_box.image);
     
     progress_bar.original_image = Image("progress_bar.png");
     progress_bar.image = progress_bar.original_image;
     progress_bar.sprite = Sprite(progress_bar.image);
     
     # Immediately set opacity to ensure sprites are visible
     logo.sprite.SetOpacity(1);
     progress_box.sprite.SetOpacity(1);
     progress_bar.sprite.SetOpacity(1);
     
     # Function to position all elements
     fun refresh_callback() {
       screen_width = Window.GetWidth();
       screen_height = Window.GetHeight();
       
       # Only position if we have valid dimensions
       if (screen_width > 0 && screen_height > 0) {
         # Center the logo vertically and horizontally
         logo_width = logo.image.GetWidth();
         logo_height = logo.image.GetHeight();
         logo_x = Window.GetX() + (screen_width - logo_width) / 2;
         logo_y = Window.GetY() + (screen_height - logo_height) / 2 - 100; # Slightly above center
         logo.sprite.SetPosition(logo_x, logo_y, 1000);
         logo.sprite.SetOpacity(1);
         
         # Position progress box: centered horizontally, near bottom of screen for visibility
         progress_box_width = progress_box.image.GetWidth();
         progress_box_height = progress_box.image.GetHeight();
         progress_box_x = Window.GetX() + (screen_width - progress_box_width) / 2;
         # Place at bottom of screen with some padding
         progress_box_y = Window.GetY() + screen_height - progress_box_height - 100;
         
         # Store box position for progress bar positioning
         progress_box.x = progress_box_x;
         progress_box.y = progress_box_y;
         
         progress_box.sprite.SetPosition(progress_box_x, progress_box_y, 2000);
         progress_box.sprite.SetOpacity(1);
         
         # Position progress bar: centered inside the box
         # Use current scaled width (or original if not scaled yet)
         current_bar_width = progress_bar.image.GetWidth();
         current_bar_height = progress_bar.image.GetHeight();
         box_padding_x = (progress_box_width - current_bar_width) / 2;
         box_padding_y = (progress_box_height - current_bar_height) / 2;
         progress_bar_x = progress_box_x + box_padding_x;
         progress_bar_y = progress_box_y + box_padding_y;
         progress_bar.sprite.SetPosition(progress_bar_x, progress_bar_y, 3000);
         progress_bar.sprite.SetOpacity(1);
       } else {
         # If dimensions not available, use fixed positions for testing
         logo.sprite.SetPosition(100, 100, 1000);
         logo.sprite.SetOpacity(1);
         progress_box.sprite.SetPosition(100, 600, 2000);
         progress_box.sprite.SetOpacity(1);
         progress_bar.sprite.SetPosition(100, 650, 3000);
         progress_bar.sprite.SetOpacity(1);
       }
     }
     
     # Set refresh function to keep everything positioned
     Plymouth.SetRefreshFunction(refresh_callback);
     
     # Try to position elements immediately (may not work if display not ready)
     # This ensures sprites are at least created and visible
     refresh_callback();
     
     # Initialize display when ready - position elements when display is available
     fun OnDisplayInit() {
       refresh_callback();
     }
     
     # Function to handle boot progress updates
     fun OnBootProgress(duration, progress) {
       # Calculate new width based on progress (0.0 to 1.0)
       new_width = Math.Int(progress_bar.original_image.GetWidth() * progress);
       
       # Ensure minimum width for visibility
       if (new_width < 1) {
         new_width = 1;
       }
       
       # Scale the progress bar image horizontally
       progress_bar.image = progress_bar.original_image.Scale(new_width, progress_bar.original_image.GetHeight());
       progress_bar.sprite.SetImage(progress_bar.image);
       
       # Recalculate position to keep it centered in the box
       screen_width = Window.GetWidth();
       screen_height = Window.GetHeight();
       if (screen_width > 0 && screen_height > 0) {
         # Get current box position (stored in refresh_callback)
         progress_box_width = progress_box.image.GetWidth();
         progress_box_height = progress_box.image.GetHeight();
         progress_box_x = Window.GetX() + (screen_width - progress_box_width) / 2;
         progress_box_y = Window.GetY() + screen_height - progress_box_height - 100;
         
         # Center the scaled progress bar inside the box
         current_bar_width = progress_bar.image.GetWidth();
         current_bar_height = progress_bar.image.GetHeight();
         box_padding_x = (progress_box_width - current_bar_width) / 2;
         box_padding_y = (progress_box_height - current_bar_height) / 2;
         progress_bar_x = progress_box_x + box_padding_x;
         progress_bar_y = progress_box_y + box_padding_y;
         progress_bar.sprite.SetPosition(progress_bar_x, progress_bar_y, 3000);
       }
     }
     
     # Register boot progress callback
     Plymouth.SetBootProgressFunction(OnBootProgress);
     
     # Function called when Plymouth quits
     fun OnQuit() {
       logo.sprite.SetOpacity(0);
       progress_box.sprite.SetOpacity(0);
       progress_bar.sprite.SetOpacity(0);
     }
     SCRIPT
   '';
in

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      # ASUS specific hardware configuration
      ./asus-dialpad.nix
      #import Niri WM
      ./niri.nix
      # GPU offloading configuration
      ./gpu-offload.nix
      # Borg backups to external SSD (added 2026-12-21)
      ./backups.nix
    ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  # Use "auto" to let systemd-boot pick a suitable console mode
  boot.loader.systemd-boot.consoleMode = "auto";
  boot.loader.efi.canTouchEfiVariables = true;

  # Plymouth boot splash screen
  # Step 1: Custom theme with logo only (progress bars will be added next)
  boot.plymouth = {
    enable = true;
    theme = "spectreos";
    themePackages = [ spectreos-plymouth-theme ];
  };

  # 2026-06-09: Kernel pin removed (step 2 of unpin ladder).
  # Step 1 (clean config + pinned 7.0.5) confirmed 5-6W idle + clean S0i3 suspend.
  # 7.0.11 tested successfully — 5-6W idle, ~8h battery, S0i3 working (gen 209).
  # 2026-06-28: Moved to 7.1 — 7.0.x designated EOL at 7.0.14; 7.1.2 current stable.
  # 2026-09-03: Tried 7.2 (7.1.x reached EOL) — reverted. nvidiaPackages.stable
  # (595.71.05, the only 595.x on the nixos channel for linux_7_2) fails to build:
  # `nvidia/os-interface.c:732: error: implicit declaration of function 'strncpy'`
  # against the 7.2.3 kernel headers. nixpkgs-unstable already carries a newer
  # nvidia stable (595.99.02) but that wasn't verified against the module build
  # (only the userspace nvidia-x11 package was test-built, not kernelModules).
  # Staying on 7.1 until either nixos-channel picks up a fixed nvidia build or
  # the next LTS kernel lands — then move straight to nixos-unstable + LTS.
  # 2026-09-19: linux_7_1 has since been hard-removed upstream (EOL, not just
  # deprecated — any rebuild against 7.1 now throws). Root-caused via nixpkgs
  # issue #554125: NVIDIA 595.71.05 never included <string.h> itself and relied
  # on it being pulled in transitively; the kernel's strncpy->strscpy migration
  # broke that assumption. Fixed upstream in NVIDIA 595.9x+, but nixpkgs hasn't
  # backported it to the nixos-26.05 channel's default nvidiaPackages.stable
  # (issue open a month with no PR). Moving to 7.2 with an explicit NVIDIA
  # 595.91.07 pin via mkDriver in gpu-offload.nix instead of nvidiaPackages.stable
  # — verified both the kernel module and userspace package build clean against
  # this channel's linux_7_2 (7.2.6). Stays entirely on the nixos channel, no
  # nixos-unstable mixing. See project_kernel7_migration memory for full detail.
  # 2026-11-03: linux_7_2 EOL'd upstream; no 7.x LTS has landed yet. Moved to 7.3
  # (7.3.1). Re-checked nvidiaPackages.stable on this channel first — still the
  # same unfixed 595.71.05, still hits the identical strncpy build failure against
  # 7.3.1 headers (nixpkgs #554125 remains unresolved months later). Kept the same
  # 595.91.07 mkDriver pin from the 7.2 move — re-verified it builds clean (both
  # kernel module and userspace) against 7.3.1 too, no version bump needed on the
  # driver side this time.
  # 2026-12-09: still no LTS. Moved base to nixos-unstable (see nixpkgs.pkgs above)
  # and switched this from the named `linux_7_3` to `linux_latest`, so the kernel
  # series rides unstable's newest point release automatically from here on —
  # deliberate, since NVIDIA is the only thing that can break from that movement,
  # and it's pinned independently via mkDriver below. When a real LTS kernel
  # eventually ships, swap this back to a named pin (e.g. `linux_7_X`) — that's
  # intended to be the ONLY change left to make at that point.
  # 2026-12-23: 7.3 announced as LTS (kernel.org longterm table: maintainers
  # Greg Kroah-Hartman & Sasha Levin, projected EOL Oct 2028). Pinned back to the
  # named series as planned above. The system stays on nixos-unstable, so 7.3.x
  # point releases still arrive with channel updates; only the series is fixed.
  # No-op at pin time: linuxPackages_latest and linux_7_3 were both 7.3.8 on
  # channel 27.05pre1137158. nixpkgs' default `linuxPackages` was still 6.18 then,
  # so the named pin is required rather than the LTS alias.
  boot.kernelPackages = pkgs.linuxKernel.packages.linux_7_3;

  # 2026-06-09: ALL diagnostic kernel params removed to match gen 198 (the only good gen).
  # Verified via /proc/cmdline that gen 198 boots with NO extra params — no iommu=pt,
  # no acpi_osi=Linux, no amd_pstate=passive, no pci=noaer. The diagnostic params added
  # during the 2026-06-04 power investigation (amd_pstate=passive, pci=noaer, ppfeaturemask,
  # amd_pmf blacklist, amd_pmc disable_workarounds) were present on every BAD generation
  # and absent from gen 198 — they are now the prime suspect for the persistent regression
  # (ppfeaturemask=0xffff7fff disables PP_GFXOFF, which blocks APU deep idle AND S0i3).
  # History: iommu=pt + acpi_osi=Linux were added for the 7.0.9/7.0.10 NVIDIA MSI IRQ
  # regression era (resolved in 26.05's 7.0.10 build); gen 198 never had them.
  boot.kernelParams = [ ];

  # 2026-06-09: amd_pmf blacklist removed — gen 198 (good power) runs with amd_pmf loaded.
  # The blacklist was a 2026-06-04 diagnostic that produced no improvement.
  
  #Asus specific firmware controllers
  services.fwupd.enable = true;
  # 2026-12-25: was `hardware.enableAllFirmware = true`. On channel 27.05pre1151249
  # that broke the whole system build: enableAllFirmware adds facetimehd-calibration
  # (MacBook webcam firmware), whose extraction depends on unar → gnustep-base, which
  # failed to compile in that snapshot ("compiler does not implement
  # -fconstant-string-class"). enableAllFirmware only adds 4 extras over the
  # redistributable set: broadcom-bt, b43 (old Broadcom Wi-Fi), xone-dongle (Xbox
  # wireless adapter), facetimehd. None of them match PX13 hardware (MediaTek
  # mt7925e Wi-Fi/BT, AMD GPU/CPU). Everything the PX13 uses (linux-firmware:
  # amdgpu, mediatek, AMD microcode) is in the redistributable set.
  # NOTE for the SpectreOS base: enableAllFirmware may still be worth it there for
  # broad store-PC hardware (Broadcom Wi-Fi), but it carries this kind of breakage.
  hardware.enableRedistributableFirmware = true;
  
  # Power management - works with both GNOME and Niri
  # This is what GNOME's power save mode uses, so they work together
  services.power-profiles-daemon.enable = true;

  # Enable runtime PM for the MediaTek mt7925e wifi card (PCI 0000:c3:00.0)
  # Without this the card stays fully powered even when idle, running hot on weak signals
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x14c3", ATTR{device}=="0x7925", ATTR{power/control}="auto"
  '';

  # Configure logind for better power management
  # NixOS 25.11: All logind options moved to settings.Login
  services.logind = {
    settings = {
      Login = {
        HandlePowerKey = "suspend";
        HandleSuspendKey = "suspend";
        HandleHibernateKey = "hibernate";
        HandleLidSwitch = "suspend";
        HandleLidSwitchExternalPower = "ignore";
      };
    };
  };

  #enable flatpak for 3rd party software containers
  services.flatpak.enable = true;

  # Virtualisation (KVM/QEMU)
  virtualisation.libvirtd = {
    enable = true;
    qemu.package = pkgs.qemu_kvm;
  };

  networking.hostName = "PX13"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/Los_Angeles";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  # NixOS 25.11: Options moved out of services.xserver
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;
  services.printing.drivers = [
    pkgs.brgenml1lpr          # Brother generic LPR (covers MFC-L5800DW)
    pkgs.brgenml1cupswrapper  # Brother generic CUPS wrapper
  ];

  # mDNS — allows CUPS to discover Brother printers on the local network
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  # dconf — required for home-manager GTK/dconf settings activation
  programs.dconf.enable = true;

  # XDG desktop portals — file pickers, screen sharing, etc. for Wayland apps
  # TODO: Remove xdg-desktop-portal-wlr — crashes on every session start (niri uses
  # ext-screencopy-v1, wlr portal requires wlr-screencopy-unstable-v1; incompatible).
  # Noctalia GPU Screen Recorder uses -w screen (KMS) and doesn't need the portal to
  # actually work — only needs a compositor portal running for its preflight check.
  # Revisit when noctalia 5 lands or a niri-compatible portal exists.
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk pkgs.xdg-desktop-portal-wlr ];
    config.common.default = [ "gtk" ];
    config.common."org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
    config.common."org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
  };

  # Color management service (colord)
  # Manages ICC color profiles for displays and printers
  # Profiles set in GNOME will persist and work across all sessions (including Niri)
  services.colord.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;

    extraConfig.pipewire."10-clock-rate" = {
      "context.properties" = {
        "default.clock.rate" = 48000;
        "default.clock.allowed-rates" = [ 44100 48000 88200 96000 176400 192000 ];
      };
    };
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with 'passwd'.
  users.users.miles = {
    isNormalUser = true;
    description = "Miles Chatterji";
    # All groups: networkmanager (networking), wheel (sudo), video/render (GPU access), 
    # uinput/input/i2c (ASUS DialPad hardware access)
    extraGroups = [ "networkmanager" "wheel" "video" "render" "uinput" "input" "i2c" "libvirtd" ];
    packages = with pkgs; [
    #  thunderbird
    ];
  };

  # nix-ld — allows running unpatched non-NixOS binaries
  programs.nix-ld.enable = true;

  # Install firefox.
  programs.firefox.enable = true;

  # Use ZSH
  programs.zsh.enable = true;
  users.defaultUserShell = pkgs.zsh;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # 2026-12-09: system base switched from the `nixos` (stable 26.05) channel to
  # `nixos-unstable`, reusing the `unstable` import already registered at root
  # (same one `niri.nix`'s `unstable.noctalia` etc. have been pulling from all
  # along). This makes `pkgs` resolve the same way for every module in this repo
  # (configuration.nix, niri.nix, gpu-offload.nix, asus-dialpad.nix all share the
  # same `pkgs` module argument) — one coherent snapshot everywhere, deliberately
  # avoiding the "frozen kernel + rolling everything else" mismatch that caused
  # the 2026-06 power regression (see project_kernel7_migration memory).
  # Rationale: audited every `boot.kernelModules`/`extraModulePackages` reference
  # in this repo first — NVIDIA (gpu-offload.nix) is the ONLY out-of-tree kernel
  # module here; `uinput`/`i2c-dev`/`asus_nb_wmi` are all in-tree. So the kernel
  # series itself is safe to let roll forward with unstable — nothing else is
  # version-coupled to it. NVIDIA stays explicitly version-pinned via `mkDriver`
  # (see gpu-offload.nix), re-verified on a deliberate schedule rather than
  # forced by every channel update. home-manager's own channel moved to `master`
  # the same day, for the same coherence reason, on the user-level side.
  # 2026-12-09 (later same day): dropped the `nixpkgs.pkgs = unstable;` override
  # that originally implemented the above. It was only a stand-in while the root
  # `nixos` channel still pointed at stable (no interactive sudo to switch it from
  # the agent session). Now the root `nixos` channel itself tracks nixos-unstable,
  # so `pkgs` already resolves there — and the separate `unstable` channel turned
  # out to sit on a different revision (27.05pre1138872 vs the nixos channel's
  # 27.05pre1137158), so keeping the override would have mixed module code from
  # one snapshot with packages from another. Without it, modules and packages
  # both come from the nixos channel — one coherent snapshot, as intended.
  # home-manager follows too, via nix.nixPath's `${pkgs.home-manager.src}` below.

  # Enable experimental Nix features
  # nix-command: Enables the new nix command (nix search, nix shell, etc.)
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Added 2026-05-08 for SpectreOS Updater compatibility.
  # home-manager does NOT set its own NIX_PATH entry — it relies on <home-manager/...>
  # being resolvable at evaluation time. Without this, 'home-manager switch' fails after
  # a nixos-rebuild because the channel path is no longer guaranteed to exist.
  # Pointing at pkgs.home-manager.src keeps the pinned version in lock-step with the binary.
  nix.nixPath = [
    "home-manager=${pkgs.home-manager.src}"
    "nixpkgs=/nix/var/nix/profiles/per-user/root/channels/nixos"
    "nixos-config=/etc/nixos/configuration.nix"
    "/nix/var/nix/profiles/per-user/root/channels"
  ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  # Most user packages have been migrated to Home Manager
  # Keep these at system level for TTY/recovery access and multi-user availability
  environment.systemPackages = with pkgs; [
  #  vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.

  # SpectreOS Updater — GTK4/Rust GUI for package management and system updates.
  # Added 2026-05-08. Source lives in SpectreOS26.05 (the portable project base);
  # absolute path is intentional — the host config has no apps/ subdirectory.
  # package.nix uses ./ relative to itself, so the absolute callPackage path is safe.
  (pkgs.callPackage /home/miles/Documents/SpectreOS26.05/apps/spectreos-updater/package.nix {})

  neovim  # Keep for TTY/recovery editing
  git     # Keep for version control in TTY/recovery
  wget    # Keep for downloads in TTY/recovery
  fwupd   # System firmware updates
  busybox # System utilities
  lshw    # Hardware info (system-level)
  colord  # Color management daemon (for ICC profile management)
  nvtopPackages.full

  # Added 2026-05-08 — required by the SpectreOS Updater's System tab.
  # home-manager is invoked as 'bash -l -c home-manager switch' by the updater;
  # it must be on PATH at the system level so it's available before a user session starts.
  home-manager
  ];

  # Autostart systemd systemctl configs for apps that should open with other apps. 

  # Autostart proton-bridge and make it availalbe to all email clients upon opening them.

  # Dropbox service has been migrated to Home Manager
  # See ~/.config/home-manager/home.nix for systemd.user.services.dropbox

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # Security wrapper for gsr-kms-server to grant sys_admin capability
  # gpu-screen-recorder requires gsr-kms-server to have sys_admin capability
  # to access DRM/KMS devices without root privileges
  # This wrapper will be created at /run/wrappers/bin/gsr-kms-server
  security.wrappers.gsr-kms-server = {
    source = "${pkgs.gpu-screen-recorder}/bin/gsr-kms-server";
    owner = "root";
    group = "root";
    capabilities = "cap_sys_admin+ep";
  };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # Dropbox ports below.
  networking.firewall = {
    allowedTCPPorts = [ 17500 ];
    allowedUDPPorts = [ 17500 ];
  };
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  # SpectreOS identity — overrides NixOS defaults in /etc/os-release and /etc/lsb-release.
  # ID_LIKE=nixos preserves NixOS tooling compatibility. lib.mkForce is required because
  # NixOS sets these files with high priority.
  environment.etc."spectreos/upgrade-helper.sh" = {
    text = ''
      #!/usr/bin/env bash
      set -euo pipefail
      VERSION="''${1:?Usage: upgrade-helper.sh <version>}"
      export PATH="/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:$PATH"
      nix-channel --add "https://nixos.org/channels/nixos-$VERSION" nixos
      nix-channel --add "https://github.com/nix-community/home-manager/archive/release-$VERSION.tar.gz" home-manager
      nix-channel --update
      nixos-rebuild switch --upgrade
    '';
    mode = "0755";
  };

  environment.etc."spectreos/rebuild-helper.sh" = {
    text = ''
      #!/usr/bin/env bash
      set -euo pipefail
      export PATH="/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:$PATH"
      nix-channel --update
      nixos-rebuild switch
    '';
    mode = "0755";
  };

  environment.etc."spectreos/dry-run-helper.sh" = {
    text = ''
      #!/usr/bin/env bash
      set -euo pipefail
      export PATH="/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:$PATH"
      nix-channel --update
      nixos-rebuild dry-build 2>&1
    '';
    mode = "0755";
  };

  environment.etc."spectreos/rollback-helper.sh" = {
    text = ''
      #!/usr/bin/env bash
      set -euo pipefail
      GENERATION="''${1:?Usage: rollback-helper.sh <generation>}"
      export PATH="/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:$PATH"
      nix-env --switch-generation "$GENERATION" --profile /nix/var/nix/profiles/system
      /nix/var/nix/profiles/system/bin/switch-to-configuration switch
    '';
    mode = "0755";
  };

  environment.etc."spectreos/list-generations-helper.sh" = {
    text = ''
      #!/usr/bin/env bash
      set -euo pipefail
      export PATH="/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:$PATH"
      nix-env --list-generations --profile /nix/var/nix/profiles/system
    '';
    mode = "0755";
  };

  # Allow wheel-group users to run the SpectreOS helper scripts without a password prompt.
  security.sudo.extraConfig = ''
    %wheel ALL=(root) NOPASSWD: /etc/spectreos/upgrade-helper.sh *
    %wheel ALL=(root) NOPASSWD: /etc/spectreos/rebuild-helper.sh
    %wheel ALL=(root) NOPASSWD: /etc/spectreos/dry-run-helper.sh
    %wheel ALL=(root) NOPASSWD: /etc/spectreos/rollback-helper.sh *
    %wheel ALL=(root) NOPASSWD: /etc/spectreos/list-generations-helper.sh
  '';

  environment.etc."os-release".text = lib.mkForce ''
    NAME="SpectreOS"
    PRETTY_NAME="SpectreOS"
    ID=spectreos
    ID_LIKE=nixos
    LOGO="nix-snowflake"
    ANSI_COLOR="0;38;2;126;186;228"
  '';

  environment.etc."lsb-release".text = lib.mkForce ''
    DISTRIB_ID=SpectreOS
    DISTRIB_DESCRIPTION="SpectreOS"
  '';

  system.stateVersion = "25.11"; # Did you read the comment?

}
