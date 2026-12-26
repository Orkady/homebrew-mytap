cask "pi-web" do
  version "0.25.0"
  sha256 "c6809d524be392884ddae82149a8f0366de10159a1c899cce9ae565c7e1eb48f"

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
    "~/Library/Caches/io.github.agegr.pi-web",
    "~/Library/Caches/Pi Web",
    "~/Library/HTTPStorages/io.github.agegr.pi-web",
    "~/Library/Logs/Pi Web",
    "~/Library/Preferences/io.github.agegr.pi-web.plist",
  ]
end
