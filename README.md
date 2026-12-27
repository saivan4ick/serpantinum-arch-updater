# Arch Updater

Update packages from the Arch repositories and AUR.

## Requirements

- `pacman-contrib` — provides `checkupdates` for repository updates.
- `yay` — optional, enables AUR update checks and AUR updates.
- A supported terminal `$TERMINAL` — used to run updates interactively.

![Arch Updater](preview.jpg)

## Local development
Clone the repository and link the plugin:
```
git clone https://github.com/saivan4ick/serpantinum-arch-updater.git
cd serpantinum-arch-updater
serpantinum plugin validate .
serpantinum plugin link .
```

## License
MIT. See [LICENSE](./LICENSE)
