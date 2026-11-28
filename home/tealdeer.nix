{
  # tldr pages, short examples per command.
  # refreshes its cache during a call once it is older than 30 days, no background timer.
  programs.tealdeer = {
    enable = true;
    enableAutoUpdates = false;
    settings.updates.auto_update = true;
  };
}
