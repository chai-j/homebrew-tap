class MetacubexdCompanion < Formula
  desc "Hosted config companion and dashboard for an existing mihomo instance"
  homepage "https://github.com/chai-j/metacubexd"
  url "https://github.com/chai-j/metacubexd/releases/download/v1.280.2.2/metacubexd-companion.tar.gz"
  sha256 "d00c3ba69abe0e95407f44a7787cd9acb341f81515d16a2dd533eec2f4926039"
  license "MIT"

  depends_on "node"

  def install
    libexec.install "server", "public", "scripts"
    (var/"log").mkpath
    node = formula_opt_bin("node") / "node"

    (bin/"metacubexd-companion").write <<~EOS
      #!/bin/bash
      set -e
      export COMPANION_DATA_DIR="${COMPANION_DATA_DIR:-$HOME/.config/metacubexd-companion}"
      export MIHOMO_CONFIG="${MIHOMO_CONFIG:-#{etc}/mihomo/config.yaml}"
      export MIHOMO_HOME="${MIHOMO_HOME:-#{etc}/mihomo}"
      export HOST="${HOST:-127.0.0.1}"
      export PORT="${PORT:-8099}"
      export NITRO_HOST="$HOST"
      export NITRO_PORT="$PORT"
      export UI_DIST="${UI_DIST:-#{libexec}/public}"
      TOKEN_FILE="${COMPANION_DATA_DIR}/token"
      case "${1:-}" in
        info|status|url|token|--help|-h)
          echo "metacubexd-companion"
          echo "  dashboard:   http://${HOST}:${PORT}"
          echo "  control API: http://${HOST}:${PORT}/api/control"
          echo "  mihomo WebUI: http://127.0.0.1:9090/ui/ (after enabling in Config page or setup-webui)"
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
            echo "  token:       (not generated yet; start the service once with: brew services start metacubexd-companion)"
          fi
          exit 0
          ;;
      esac
      echo "[metacubexd-companion] dashboard: http://${HOST}:${PORT}"
      echo "[metacubexd-companion] token: stored in ${TOKEN_FILE} (run: metacubexd-companion info)"
      echo "[metacubexd-companion] mihomo config: ${MIHOMO_CONFIG}"
      exec "#{node}" "#{libexec}/server/index.mjs" "$@"
    EOS
    chmod 0755, bin/"metacubexd-companion"

    (bin/"metacubexd-companion-setup-webui").write <<~EOS
      #!/bin/bash
      set -e
      export MCXD_UI_DIR="#{libexec}/public"
      exec "#{node}" "#{libexec}/scripts/setup-webui.mjs" "$@"
    EOS
    chmod 0755, bin/"metacubexd-companion-setup-webui"
  end

  def caveats
    <<~EOS
      metacubexd-companion serves its dashboard and config API at:
        http://127.0.0.1:8099

      Show the service URL, token and config path at any time:
        metacubexd-companion info

      Start it now and at login:
        brew services start metacubexd-companion

      To enable the fork WebUI through mihomo, open the Config page in
      http://127.0.0.1:8099 and use "Mihomo WebUI Integration", or run:
        metacubexd-companion-setup-webui --dir #{etc}/mihomo/ui-fork
      Then set `external-ui: ui-fork` in #{etc}/mihomo/config.yaml, comment
      out `external-ui-url`, restart mihomo and open:
        http://127.0.0.1:9090/ui/

      The companion service must stay running for config editing to work.
    EOS
  end

  service do
    run [opt_bin/"metacubexd-companion"]
    keep_alive true
    working_dir var
    log_path var/"log/metacubexd-companion.log"
    error_log_path var/"log/metacubexd-companion.err.log"
  end

  test do
    assert_path_exists libexec/"server/index.mjs"
    assert_path_exists libexec/"public/index.html"
    ENV["COMPANION_DATA_DIR"] = (testpath/"data").to_s
    system bin/"metacubexd-companion-setup-webui", "--dir", testpath/"ui",
           "--mihomo-config", testpath/"missing.yaml", "--token", "test-token"
    assert_match "controlBase", (testpath/"ui/config.js").read
    assert_match "dashboard:", shell_output("#{bin}/metacubexd-companion info")
  end
end
