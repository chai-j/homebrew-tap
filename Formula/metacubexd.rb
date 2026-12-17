class Metacubexd < Formula
  desc "Hosted config companion and dashboard for an existing mihomo instance"
  homepage "https://github.com/chai-j/metacubexd"
  url "https://github.com/chai-j/metacubexd/releases/download/v1.280.2.5/metacubexd.tar.gz"
  sha256 "c81476f063dfac646aa78451d249fc73f13ad5893c87ce534897acd121c7fa54"
  license "MIT"

  depends_on "node"

  def install
    libexec.install "server", "public", "scripts"
    (var/"log").mkpath
    node = formula_opt_bin("node") / "node"

    (bin/"metacubexd").write <<~EOS
      #!/bin/bash
      set -e
      export COMPANION_DATA_DIR="${COMPANION_DATA_DIR:-$HOME/.config/metacubexd}"
      export MIHOMO_CONFIG="${MIHOMO_CONFIG:-#{etc}/mihomo/config.yaml}"
      export MIHOMO_HOME="${MIHOMO_HOME:-#{etc}/mihomo}"
      export HOST="${HOST:-127.0.0.1}"
      export PORT="${PORT:-8099}"
      export NITRO_HOST="$HOST"
      export NITRO_PORT="$PORT"
      TOKEN_FILE="${COMPANION_DATA_DIR}/token"
      case "${1:-}" in
        info|status|url|token|--help|-h)
          echo "metacubexd"
          echo "  dashboard:   http://${HOST}:${PORT}"
          echo "  control API: http://${HOST}:${PORT}/api/control"
          echo "  mihomo WebUI: http://127.0.0.1:9090/ui/"
          echo "  config:      ${MIHOMO_CONFIG}"
          echo "  token file:  ${TOKEN_FILE}"
          if [ -f "$TOKEN_FILE" ]; then
            if [ "${1:-}" = "token" ]; then
              cat "$TOKEN_FILE"
              echo
            else
              echo "  token:       $(cat "$TOKEN_FILE")"
            fi
          else
            echo "  token:       (not generated yet; start the service once with: brew services start metacubexd)"
          fi
          exit 0
          ;;
      esac
      echo "[metacubexd] dashboard: http://${HOST}:${PORT}"
      echo "[metacubexd] token: stored in ${TOKEN_FILE} (run: metacubexd info)"
      echo "[metacubexd] mihomo config: ${MIHOMO_CONFIG}"
      exec "#{node}" "#{libexec}/server/index.mjs" "$@"
    EOS
    chmod 0755, bin/"metacubexd"
  end

  def caveats
    <<~EOS
      metacubexd serves its dashboard and config API at:
        http://127.0.0.1:8099

      Show the service URL, token and config path at any time:
        metacubexd info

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
  end
end
