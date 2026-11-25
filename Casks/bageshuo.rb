cask "bageshuo" do
  version "1.1.0"
  sha256 "e2c233bacba1427f1f024a32c357f9a8aad36a0101bac606ae06dea0820c173a"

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
