class MetacubexdCompanion < Formula
  desc "Hosted config companion and dashboard for an existing mihomo instance"
  homepage "https://github.com/chai-j/metacubexd"
  url "https://github.com/chai-j/metacubexd/releases/download/v1.280.2-companion.1/metacubexd-companion-1.280.2.tar.gz"
  sha256 "17f356934e78b55ae9774f4159c8cb83d21b5e24feb3e0af47e633c8da665924"
  license "MIT"

  depends_on "node"

  def install
    libexec.install "server", "public", "scripts"
    (var/"log").mkpath
    node = formula_opt_bin("node") / "node"

    (bin/"metacubexd-companion").write <<~EOS
      #!/bin/bash
      set -e
      export MIHOMO_CONFIG="${MIHOMO_CONFIG:-#{etc}/mihomo/config.yaml}"
      export MIHOMO_HOME="${MIHOMO_HOME:-#{etc}/mihomo}"
      export HOST="${HOST:-127.0.0.1}"
      export PORT="${PORT:-8099}"
      export NITRO_HOST="$HOST"
      export NITRO_PORT="$PORT"
      echo "[metacubexd-companion] dashboard: http://${HOST}:${PORT}"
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

      Start it now and at login:
        brew services start metacubexd-companion

      To use the fork WebUI through mihomo instead:
        metacubexd-companion-setup-webui --dir #{etc}/mihomo/ui-fork
      then set `external-ui: ui-fork` in #{etc}/mihomo/config.yaml
      and comment out `external-ui-url`. Restart mihomo and open:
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
  end
end
