<h1>Bazzite Updater</h1>

<h2 align="center">A Graphical Frontend for the updating and rebasing tools used by Bazzite, configurable for any Linux distro!</h2>

![Updating Screen](screenshots/update_drawer.png)

<h1 align="center">Features</h1>

<p>This is a convenient, easy-to-use interface for updating your Linux system. While primarily designed for Bazzite, it has been designed so that it can be easily integrated into any linux distro that meets its requirements. Feel free to ask if you are interested in implementing it!</p>

- Simple and powerful
- Full support for all input types (keyboard/mouse, controller, touchscreen)

<br>

<h1 align="center">Icons</h1>

<p>The custom icons used by this app come from Bazzite.</p>

- https://github.com/ublue-os/bazzite/blob/main/system_files/desktop/shared/usr/share/ublue-os/bazzite/update.svg
- https://github.com/ublue-os/bazzite/blob/main/system_files/desktop/shared/usr/share/ublue-os/bazzite/logo.svg

<br>

<h1 align="center">Other Linux Distributions</h1>

<p>If you are a developer that wants to ship Bazzite Updater for your own distribution, I would be happy to help make that happen!</p>

<br>

<h1 align="center">Requirements</h1>

By default, this interface is configured to use bazzite's `uupd` system service for updating and `bazzite-rollback-helper` for rolling back updates. If you do not use these systems, you will need to edit `/etc/bazzite-updater/config.ini` to match your systems.

- This is not currently tested with packages older than the latest within Fedora and Arch linux.

<br>

<h1 align="center">Where to Install the Latest Release</h1>

The app is available in [Terra](https://docs.terrapkg.com/usage/installing/). Once the installation instructions are met, the package will be available as `bazzite-updater`.

```bash
sudo dnf install bazzite-updater
```

It is also posted to the github releases.

- https://github.com/rfrench3/bazzite_updater/releases

<br>

<h1 align="center">Configuration</h1>

In `/etc/bazzite-updater`, edit `config.ini` to change your update/rollback commands and edit `KAboutData_OS.json` (if desired) to match your Linux distro. Edit `rebase-targets.json` with a list of targets you wish for users to be able to rebase to. 
Example config.ini files for a few common distros can be found in the `other-distro-configs` folder in this repository.

KAboutData_OS.json is able to use certain placeholder values to automatically
insert specific values into the AboutData. Any top-level value can be replaced
by a variable within os-release by using the format `%OsRelease.ENTRY`, and
the current date by using `%CurrentYear`. `%OsRelease.ENTRY` must be the entire
field while `%CurrentYear` can be anywhere within its string. See the default 
file for examples.

Note that a lot of the handling to present errors to users expects the command's
output in the following json format, though without it only these features will stop working.
Until issue #92 is resolved, I recommend the following format:
```json
level = enum (INFO, DEBUG, WARN, ERROR)
msg = string
module = string
status = enum (starting, running, finished)
exit_code = int
output = string



module starting:  {"level":"INFO","msg":"","module":"<system/brew/flatpak/etc>","status":"starting","output":"Starting <system/brew/flatpak/etc> module."}
module running:   {"level":"INFO","msg":"","module":"<system/brew/flatpak/etc>","status":"running","output":"<the normal command output>"}
module finished:  {"level":"INFO","msg":"","module":"<system/brew/flatpak/etc>","status":"finished","exit_code":<exit code integer>,"output":"<system/brew/flatpak/etc> module has completed/failed/etc."}
```


If you remove a line from the config, it will hide relevant sections of the UI or properly show that the feature is not available.

<p>Preferences that only affect the interface, like the reboot reminder shown on exit, are in the app's <b>Settings</b> page and get stored in <code>~/.config/bazzite-updaterrc</code>. Commands are never read from the home directory.</p>

<br>

<h1 align="center">License</h1>

<p>GPL-2.0-or-later. See LICENSES for details.</p>

<br>

<h1 align="center">Developer Instructions</h1>

I develop this project in a devcontainer with Zed and test it on bazzite by building it in a fedora distrobox and running on host. A justfile is present for specific scripts, which can be easily run using `just`.
