# Teal Updater (Previously called Bazzite Updater)
    
Teal Updater is a specialized GUI App for interacting with the updating and rebasing tools used by atomic Linux systems, configurable for any Linux distro! 
Review [PACKAGING.md](PACKAGING.md) for details on integrating it with your own project.

![Updating Screen](screenshots/update_drawer.png)

# Features

- Simple presentation for powerful features
- Full support for all input types (keyboard/mouse, controller, touchscreen) using the [qt6-controllable](https://github.com/rfrench3/controllable) module

# Requirements

This app often uses the latest KDE/Kirigami components available in upstream Fedora, so it will likely be difficult to build for projects without the latest Qt/KDE dependencies.


# Where to Install the latest release

The app is available in [Terra](https://docs.terrapkg.com/usage/installing/). Once the installation instructions are met, the package will be available as `bazzite-updater`.

```bash
sudo dnf install bazzite-updater
```

# Configuration

High-level actions, like the configured Update command and system rebase targets, can be set within `/usr/share/bazzite-updater/config.ini` or `/etc/bazzite-updater/config.ini`. Settings for the interface itself can be set within the Settings page and are stored in `~/.config/bazzite-updaterrc`.

# License

GPL-2.0-or-later. See LICENSES for details.

# Development Instructions

I develop this project in a devcontainer with Zed and test it on bazzite by building it in a fedora distrobox and running on host. A justfile is present for specific scripts, which can be easily run using `just`.

# Additional Screenshots 

![Update running](screenshots/update_running.png)
![Other Utilities](screenshots/other_utilities.png)
![Rebase Helper](screenshots/rebase_page.png)
![Announcements](screenshots/announcements.png)
![Settings](screenshots/settings.png)
