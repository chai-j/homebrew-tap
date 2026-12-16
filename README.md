# chai-j Homebrew tap

```bash
brew tap chai-j/tap
brew trust chai-j/tap
brew install metacubexd-companion
brew services start metacubexd-companion
```

- Dashboard / config API: http://127.0.0.1:8099
- Deploy the WebUI into mihomo's `external-ui` directory:

```bash
metacubexd-companion-setup-webui --dir /opt/homebrew/etc/mihomo/ui-fork
```

The `update-formula` workflow checks the latest release of
[chai-j/metacubexd](https://github.com/chai-j/metacubexd) every hour and bumps
the formula automatically, so `brew upgrade metacubexd-companion` picks up new
builds.
