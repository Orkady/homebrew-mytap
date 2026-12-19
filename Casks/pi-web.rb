cask "pi-web" do
  version "0.23.0"
  sha256 "112aec35b1a1c42fbfcedfa1cdbbe579480072e52b74f783f88f15882f37a512"

  url "https://github.com/agegr/pi-web/releases/download/v#{version}/Pi-Web-macos-arm64.zip"
  name "Pi Web"
  desc "Local browser UI for the pi coding agent"
  homepage "https://agegr.github.io/pi-web/"

  livecheck do
    url "https://github.com/agegr/pi-web/releases/latest"
    strategy :github_latest
  end

  auto_updates true
  depends_on arch: :arm64
  depends_on macos: :ventura

  app "Pi Web.app"

  # This app is ad-hoc signed and not notarized. Copying it out of the
  # downloaded archive attaches a quarantine attribute, and Gatekeeper then
  # refuses to launch it. Clearing the attributes after installation avoids
  # the first-launch "Open Anyway" step.
  postflight_steps do
    run "xattr", args: ["-cr", "/Applications/Pi Web.app"]
  end

  uninstall quit: "io.github.agegr.pi-web"

  zap trash: [
    "~/Library/Application Support/Pi Web",
    "~/Library/Caches/Pi Web",
    "~/Library/Logs/Pi Web",
  ]
end
