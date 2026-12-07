cask "bageshuo" do
  version "1.2.1"
  sha256 "fe07ab1ef6a2ab0f2cec61456ba8f83060dc04d0a2cb4336c13b59b3e5d7b665"

  url "https://codown.youdao.com/bageshuo/releases/#{version}/bageshuo_#{version}_darwin-universal.app.tar.gz"
  name "网易叭哥说"
  name "Bageshuo"
  desc "AI-powered voice input and translation tool"
  homepage "https://bug.youdao.com/"

  livecheck do
    url "https://codown.youdao.com/bageshuo/latest.json"
    strategy :json do |json|
      json["version"]
    end
  end

  auto_updates true
  depends_on :macos

  app "网易叭哥说.app"

  uninstall quit: "com.bageshuo"

  zap trash: [
    "~/Library/Application Support/com.bageshuo",
    "~/Library/Caches/com.bageshuo",
    "~/Library/HTTPStorages/com.bageshuo",
    "~/Library/Logs/com.bageshuo",
    "~/Library/Preferences/com.bageshuo.plist",
    "~/Library/Saved Application State/com.bageshuo.savedState",
    "~/Library/WebKit/com.bageshuo",
  ]
end
