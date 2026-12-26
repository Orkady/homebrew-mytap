cask "bageshuo" do
  version "1.2.3"
  sha256 "1aa1954cf0b824d5a9867a3b322bf9bff6b2ffebbd130a78bc79ed437892ffbd"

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
