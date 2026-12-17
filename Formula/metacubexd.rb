class Metacubexd < Formula
  desc "Hosted config companion and dashboard for an existing mihomo instance"
  homepage "https://github.com/chai-j/metacubexd"
  url "https://github.com/chai-j/metacubexd/releases/download/v1.280.2.5/metacubexd.tar.gz"
  sha256 "c81476f063dfac646aa78451d249fc73f13ad5893c87ce534897acd121c7fa54"
  license "MIT"

  depends_on "node"

  def install
    libexec.install "server", "public", "scripts"
    (etc/"metacubexd").mkpath
    (var/"log").mkpath
    node = formula_opt_bin("node") / "node"

    (bin/"metacubexd").write <<~EOS
      #!/bin/bash
      set -e
      export COMPANION_DATA_DIR="${COMPANION_DATA_DIR:-#{etc}/metacubexd}"
      export MIHOMO_CONFIG="${MIHOMO_CONFIG:-#{etc}/mihomo/config.yaml}"
      export MIHOMO_HOME="${MIHOMO_HOME:-#{etc}/mihomo}"
      export HOST="${HOST:-127.0.0.1}"
      export PORT="${PORT:-8099}"
      export NITRO_HOST="$HOST"
      export NITRO_PORT="$PORT"
      TOKEN_FILE="${COMPANION_DATA_DIR}/token.json"
      NODE="#{node}"

      read_token() {
        if [ ! -f "$TOKEN_FILE" ]; then
          return 1
        fi
        if [ "$(uname -s)" = "Darwin" ] && [ -z "${METACUBEXD_NO_AUTH:-}" ]; then
          if ! /usr/bin/osascript -e 'do shell script "true" with administrator privileges' >/dev/null 2>&1; then
            return 2
          fi
        fi
        "$NODE" -e 'const fs=require("fs");const raw=fs.readFileSync(process.argv[1],"utf8").trim();let t=raw;try{const o=JSON.parse(raw);if(typeof o.token==="string")t=o.token}catch{}process.stdout.write(t)' "$TOKEN_FILE"
      }

      case "${1:-}" in
        --help|-h)
          echo "usage: metacubexd [info|token]"
          echo "  info   show service URL, config path and token (token requires macOS authentication)"
          echo "  token  print only the control token (requires macOS authentication)"
          exit 0
          ;;
        token)
          if [ ! -f "$TOKEN_FILE" ]; then
            echo "token not generated yet; start the service once with: brew services start metacubexd" >&2
            exit 1
          fi
          read_token
          rc=$?
          if [ "$rc" -eq 2 ]; then
            echo "macOS authentication failed or was cancelled" >&2
            exit 1
          fi
          [ "$rc" -eq 0 ] && echo
          exit "$rc"
          ;;
        info|status|url)
          echo "metacubexd"
          echo "  dashboard:   http://${HOST}:${PORT}"
          echo "  control API: http://${HOST}:${PORT}/api/control"
          echo "  mihomo WebUI: http://127.0.0.1:9090/ui/"
          echo "  config:      ${MIHOMO_CONFIG}"
          echo "  token file:  ${TOKEN_FILE}"
          if [ -f "$TOKEN_FILE" ]; then
            token="$(read_token)"
            rc=$?
            if [ "$rc" -eq 0 ]; then
              echo "  token:       ${token}"
            else
              echo "  token:       (macOS authentication failed or was cancelled)"
              exit 1
            fi
          else
            echo "  token:       (not generated yet; start the service once with: brew services start metacubexd)"
          fi
          exit 0
          ;;
      esac

      mkdir -p "${COMPANION_DATA_DIR}"
      echo "[metacubexd] dashboard: http://${HOST}:${PORT}"
      echo "[metacubexd] token: stored in ${TOKEN_FILE} (run: metacubexd info; requires macOS authentication)"
      echo "[metacubexd] mihomo config: ${MIHOMO_CONFIG}"
      exec "$NODE" "#{libexec}/server/index.mjs" "$@"
    EOS
    chmod 0755, bin/"metacubexd"
  end

  def caveats
    <<~EOS
      metacubexd serves its dashboard and config API at:
        http://127.0.0.1:8099

      Show the service URL, token and config path (token requires macOS authentication):
        metacubexd info

      The control token is generated on first start at:
        #{etc}/metacubexd/token.json

      Start it now and at login:
        brew services start metacubexd

      To enable config editing in mihomo's WebUI, open the Config page in
      http://127.0.0.1:8099 and use "Mihomo WebUI Integration" -> "Write config.js".
      It only writes controlBase/controlToken into the current external-ui
      directory's config.js and does not modify config.yaml.
      If the external-ui directory is not writable by your user, the card
      shows the one-time chown command to run.

      The metacubexd service must stay running for config editing to work.
    EOS
  end

  service do
    run [opt_bin/"metacubexd"]
    keep_alive true
    working_dir var
    log_path var/"log/metacubexd.log"
    error_log_path var/"log/metacubexd.err.log"
  end

  test do
    assert_path_exists libexec/"server/index.mjs"
    assert_path_exists libexec/"public/index.html"
    ENV["COMPANION_DATA_DIR"] = (testpath/"data").to_s
    assert_match "dashboard:", shell_output("#{bin}/metacubexd info")
    assert_match "token not generated", shell_output("#{bin}/metacubexd token 2>&1", 1)
  end
end
