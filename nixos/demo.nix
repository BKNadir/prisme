# Example NixOS configuration used for the virtual machine test of Prisme.
{ modulesPath, lib, pkgs, ... }:
{
  imports = [ ./prisme.nix ];

  prisme.enable = true;
  prisme.user = "demo";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  fileSystems."/" = { device = "/dev/vda2"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/vda1"; fsType = "vfat"; };

  boot.initrd.availableKernelModules = [ "virtio_pci" "virtio_blk" "virtio_scsi" "sd_mod" "sr_mod" ];
  boot.kernelParams = [ "console=tty1" ];

  networking.hostName = "prisme-vm";

  users.users.demo = {
    isNormalUser = true;
    initialPassword = "password";
    extraGroups = [ "wheel" "video" "render" "input" "audio" "networkmanager" ];
  };
  security.sudo.wheelNeedsPassword = false;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.allowUnfree = true;

  # Test helpers: SSH into the VM, and several music players
  services.openssh.enable = true;
  environment.systemPackages = with pkgs; [ vlc audacity spotify strawberry ];
  system.stateVersion = "25.11";
}
