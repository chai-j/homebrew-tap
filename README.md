# chai-j Homebrew tap

```bash
brew tap chai-j/tap
brew trust chai-j/tap
brew install metacubexd-companion
brew services start metacubexd-companion
```

- Dashboard / config API: http://127.0.0.1:8099
- Show the service URL, token and config path:

```bash
metacubexd-companion info
```

To enable config editing in mihomo's own WebUI (`http://127.0.0.1:9090/ui/`),
open the Config page in the companion dashboard and use **Mihomo WebUI
Integration** -> **Write config.js**. It only updates the `config.js` file in
the current `external-ui` directory with `controlBase` and `controlToken`;
`config.yaml` is not modified.

The `update-formula` workflow checks the latest release of
[chai-j/metacubexd](https://github.com/chai-j/metacubexd) every hour and bumps
the formula automatically, so `brew upgrade metacubexd-companion` picks up new
builds.
