{ ... }:

{
  # swap file on the root ssd, created at boot. 8 GiB, red hat's minimum for 8 to 64 GB of ram without hibernation is 4.
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 8 * 1024; # MiB
    }
  ];

  # compressed cache in ram in front of the swap file, only the coldest pages reach the disk.
  boot.zswap.enable = true;

  # systemd-oomd watches each app's own scope, closes the whole app once it stalls on memory 80% of the time for 30 s.
  # only acts on a real slowdown, never on full ram alone. user slices only, the root slice would also judge system services.
  systemd.oomd.enableUserSlices = true;
}
