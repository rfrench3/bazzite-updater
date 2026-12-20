# Packaging

## Dependencies

I will always ensure the latest stable release of Fedora is able to build the package. This may change in the future, but
this project often uses the latest version of KDE frameworks, which may make it difficult to package on a slower-moving distro.

This project also relies on the [qt6-controllable](https://github.com/rfrench3/controllable) project for controller support.
If you are not using Terra, this will also need to be packaged.

## Files

The project will install itself according to CMake's settings, but for simplicity I will assume default settings such as `CMAKE_INSTALL_PREFIX=/usr` were used.

Here are all of the files that might need to be edited. `/etc/bazzite-updater` overrules `/usr/share/bazzite-updater` as is expected.

```sh
/usr
└── share
    ├── applications
    │   └── io.github.rfrench3.bazzite-updater.desktop
    ├── bazzite-updater
    │   ├── config.ini
    │   ├── KAboutData_OS.json
    │   └── rebase-targets.json
    └── icons
        └── hicolor
            └── scalable
                └── apps
                    └── io.github.rfrench3.bazzite-updater.svg
```

The application will display in the menu as "System Updater". If you replace it with a custom name and do not translate it I recommend leaving the default translations instead of removing them, because the default translated name will still make sense. If you want to change the application's icon, you will need to replace the `svg` file. Otherwise, edit the files in `/usr/share/bazzite-updater` as needed.

## System Update Command

When given input in json format (the specific format may change in the future), the system update command is able to parse specific programs like rpm-ostree and bootc. This is used to display update progress and present specific errors cleanly through
popups. If json format is not used by the command, the command will run as normal but the progress bars and additional error checks 
will not function. Also, the command must be fully uninteractive. This may become optional once the terminal is replaced with Kwi,
but will still be recommended.

```json
module = string // (If the module runs rpm-ostree or bootc, this must be set to "system" to detect their errors)
output = string
exit_code = integer on completion, otherwise not present

example:
{"module":"system","output":"<command output>"}
{"module":"system","output":"Module finished successfully.", "exit_code":0}
{"module":"flatpak","output":"<command output>"}
{"module":"flatpak","output":"Module failed.", "exit_code":1}
{"module":"brew","output":"<command output>"}
{"module":"brew","output":"Module succeeded.", "exit_code":0}
```

## Automatic updates

Set `automaticUpdateTimer` in the `[Commands]` section of `config.ini` to the systemd timer that schedules updates. Bazzite uses `uupd.timer`. Omit the key to hide the switch in Settings.

The switch runs `systemctl enable --now` or `systemctl disable --now` on that timer. The change applies to all users and takes effect immediately. Users can still run updates manually. Turning off the timer does not stop an update in progress.

## KAboutData_OS.json

KAboutData_OS.json is able to use certain placeholder values to automatically
insert specific values into the AboutData. Any top-level value can be replaced
by a variable within os-release by using the format `%OsRelease.ENTRY`, and
the current year by using `%CurrentYear`. `%OsRelease.ENTRY` must be the entire
field while `%CurrentYear` can be anywhere within its string. See the default 
file for examples.
