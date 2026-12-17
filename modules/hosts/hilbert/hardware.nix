{
  flake.aspects.hilbert.nixos = {
    # keep-sorted start
    config,
    modulesPath,
    # keep-sorted end
    ...
  }: {
    imports = [(modulesPath + "/installer/scan/not-detected.nix")];

    # keep-sorted start block=yes newline_separated=yes
    # Kernel modules for the ThinkPad T550.
    boot.initrd.availableKernelModules = [
      # keep-sorted start
      "ahci"
      "ehci_pci"
      "rtsx_pci_sdmmc"
      "sd_mod"
      "usb_storage"
      "xhci_pci"
      # keep-sorted end
    ];

    boot.kernelModules = ["kvm-intel"];

    # Enable intel microcode updates when firmware is available.
    hardware.cpu.intel.updateMicrocode = config.hardware.enableRedistributableFirmware;
    # keep-sorted end
  };
}
