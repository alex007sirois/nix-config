{
  flake.modules.nixos.work = {
    boot.binfmt = {
      emulatedSystems = [
        "armv7l-linux"
        "aarch64-linux"
      ];
      preferStaticEmulators = true;
    };
  };
}
