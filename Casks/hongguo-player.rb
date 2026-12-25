cask "hongguo-player" do
  version "1.2.39"
  sha256 "6d67e28527663708399c040a3ffdaff48497c43dca28bbfd798ec03bf0e016c8"

  url "https://github.com/yangbin1322/hongguo-player/releases/download/v#{version}/hongguo-v#{version}-macos-universal.zip"
  name "短剧播放器"
  name "Hongguo Player"
  desc "Unofficial desktop client for Hongguo short dramas"
  homepage "https://hongguo.235698.xyz/"

  livecheck do
    url "https://github.com/yangbin1322/hongguo-player/releases/latest"
    strategy :github_latest
  end

  auto_updates true
  depends_on arch: :arm64
  depends_on :macos

  app "短剧播放器.app"

  # This app is ad-hoc signed and not notarized. Copying it out of the
  # downloaded archive attaches a quarantine attribute, and Gatekeeper then
  # refuses to launch it. Clearing the attributes after installation avoids
  # the first-launch prompt.
  postflight_steps do
    run "xattr", args: ["-cr", "/Applications/短剧播放器.app"]
  end

  uninstall quit: "com.wails.hgplayer"

  zap trash: [
    "~/Library/Application Support/hgplayer",
    "~/Library/Caches/com.wails.hgplayer",
    "~/Library/HTTPStorages/com.wails.hgplayer",
    "~/Library/Preferences/com.wails.hgplayer.plist",
    "~/Library/Saved Application State/com.wails.hgplayer.savedState",
    "~/Library/WebKit/com.wails.hgplayer",
  ]
end
