# Trackpad Shortcuts

The standalone `trackpad-shortcuts` repository contains the MacBook's tab
gesture preset and installation instructions. Build and install the app from
that checkout at `~/Applications/Trackpad Shortcuts.app`.

The [denix module](../modules/trackpad-shortcuts/default.nix) registers a login
agent for that path when you apply the configuration with `nh`. The agent
starts the app when it is installed.
