# homebrew-mytap Agent 维护指南

把本文件发给新会话的 coding agent，即可让它维护这个 tap。开始前请同时阅读
`AGENTS.md`、`README.md`、要改的 cask，以及本文档。本文档只写维护流程、约束和
踩过的坑，不记录当前版本号；版本以 `Casks/*.rb` 和现场 `brew livecheck` 为准。

## 仓库与基本约束

- 仓库：`/Users/volta/Projects/homebrew-mytap`
- Tap 名：`orkady/mytap`，分支：`main`
- Remote：`git@github.com:Orkady/homebrew-mytap.git`（SSH）
- 本机已把仓库链接到 `/opt/homebrew/Library/Taps/orkady/homebrew-mytap`
- 用户已授权：完成修改并通过下方检查后，直接 `git commit` 和 `git push`，不需要再问。
- 只提交本次任务涉及的文件；不要顺手提交或删除别人留下的未提交改动。
- 不要执行 `brew install --cask ...` 安装到用户系统，除非用户明确要求。检查用
  `audit` 和 `livecheck` 即可。
- 下载的安装包、解包目录全部放 `/tmp`，结束后删除，不污染仓库。
- 不要 `git push --force`，不要改写已经推送的历史。推送前先 `git fetch` 检查远端是否有新提交。

### 网络与代理

Homebrew 联网命令、下载和 GitHub API 默认走本机代理：

```bash
export https_proxy=http://127.0.0.1:7890 \
       http_proxy=http://127.0.0.1:7890 \
       all_proxy=http://127.0.0.1:7890
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1
```

Git 通过 SSH 推送时，需要给 SSH 也指定代理：

```bash
export GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=15 -o ConnectionAttempts=1 -o "ProxyCommand=nc -X connect -x 127.0.0.1:7890 %h %p"'
```

代理不可用或 GitHub 返回错误时先如实报告，不要猜测版本号、URL 或哈希。

## 常见任务 A：检查并更新已有 cask

### 1. 检测哪些 cask 有新版

```bash
cd /Users/volta/Projects/homebrew-mytap
export https_proxy=http://127.0.0.1:7890 http_proxy=http://127.0.0.1:7890 all_proxy=http://127.0.0.1:7890
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1
brew livecheck --tap=orkady/mytap
```

输出判读：

- `1.2.3 ==> 1.2.3`：版本一致，无需更新。
- `1.2.3 ==> 1.2.4`：有新版，更新 `version` 和 `sha256`。
- `1.5.7 ==> 1.5.7,52`：通常是 cask 用的版本号与 livecheck 默认取的版本格式不一致，
  不是简单改成 `1.5.7,52`，应检查上游 appcast/JSON 后修正 `livecheck`。
- `Error: ... Unable to get versions`：先检查代理、上游地址和 `livecheck` 配置，不要直接升级版本。

### 2. 从上游确认版本号和真实下载地址

不要凭 cask 里的旧 URL 直接替换版本号，上游可能改文件名、架构后缀、打包格式或发布渠道。
按 cask 的 `homepage`、`url`、`livecheck` 找到上游，确认**最新稳定版**：

- GitHub Releases：用仓库的 `releases/latest` API 查看 tag、assets、size、digest。
  cask 的 `livecheck` URL 用网页地址 `https://github.com/OWNER/REPO/releases/latest`，
  不要写成 `api.github.com`。
- JSON 更新接口（如 `bageshuo`）：读取官方最新 JSON，使用其中实际发布的版本与平台 URL。
- Sparkle appcast（如 `hover-translate`）：读取 appcast 的 `shortVersionString`、
  `version`（build）和 `enclosure url`；cask 的 `version` 通常对应 short version。
  这种场景下用 `strategy :sparkle, &:short_version`，避免把 build 号拼进版本比较。

GitHub 最新 release 查询示例（有 `jq`）：

```bash
curl -sSL --proxy http://127.0.0.1:7890 \
  -H 'Accept: application/vnd.github+json' \
  https://api.github.com/repos/OWNER/REPO/releases/latest |
  jq '{tag: .tag_name, assets: [.assets[] | {name, size, digest, url: .browser_download_url}]}'
```

### 3. 下载安装包、计算 SHA-256、核对包内信息

在临时目录下载 cask 更新后将使用的**同一个 URL** 对应的文件：

```bash
work=$(mktemp -d /tmp/mytap-updates.XXXXXX)
cd "$work"
curl --disable --http1.1 --proxy http://127.0.0.1:7890 \
  --fail --location --silent --show-error \
  '实际下载 URL' -o artifact
shasum -a 256 artifact
```

- 必须下载完整文件后计算 `sha256`，绝不能凭印象或从旧哈希“推”一个。
- 若 GitHub API 或上游页面提供了 digest，顺便核对两者一致。
- 核对响应文件大小与上游声明大小一致（若有）。
- 若上游仅提供 `universal` 包，cask 是否限定 `arm64` 要看现有 cask 和用户要求。
  目前 `pi-web`、`hongguo-player`、`ocs-desktop`、`micyou`、`mygo-music` 限定 `arm64`；
  `bageshuo` 是 universal 且不限制架构。不要凭空扩大或缩小平台支持。

下载后检查应用包元数据，确认包名、bundle ID、版本、最低系统和架构没有变化：

```bash
# zip
ditto -x -k artifact.zip "$work/unpacked"
# tar.gz（.app.tar.gz）
mkdir -p "$work/unpacked" && tar -xzf artifact.tar.gz -C "$work/unpacked"
# dmg
hdiutil attach -nobrowse -readonly artifact.dmg

# 找到 .app 后：
plutil -p '/path/App.app/Contents/Info.plist' |
  grep -E 'CFBundleIdentifier|CFBundleShortVersionString|CFBundleVersion|LSMinimumSystemVersion|CFBundleExecutable'
lipo -archs '/path/App.app/Contents/MacOS/实际可执行文件'
codesign -dv --verbose=2 '/path/App.app' 2>&1
spctl -a -vv '/path/App.app' 2>&1 || true
```

需要卸载 dmg 时执行 `hdiutil detach '/Volumes/挂载名'`，临时目录最终整体删除。

### 4. 修改 cask

通常只改：

```ruby
version "新版本"
sha256 "新校验值"
```

其他情况按需同步：

- 下载 URL、文件名、资产格式变了：改 `url`。
- `version` 与上游展示格式不一致：先修正 `livecheck`，让检测结果与 cask 版本对齐。
- 应用改名、bundle ID 变化、最低系统变化：同步改 `name`、`app`、`depends_on`、`uninstall`。
- 签名/公证状态变化：未签名或 ad-hoc 且需要绕过 Gatekeeper 时保留/添加
  `postflight_steps` 里的 `xattr -cr`；已公证则不要保留多余的绕过。
- 数据目录变化：更新 `zap trash`，并确认不误删用户主动导出的文件或其他工具共用目录。

现有 cask 模式速查（版本号不写在此处，以文件为准）：

| Cask | 分发/检测 | 平台/依赖 | 备注 |
|---|---|---|---|
| `ocs-desktop` | GitHub `:github_latest` | arm64 | adhoc，需 `xattr` |
| `hover-translate` | 阿里云 OSS + Sparkle short version | macOS 14+ | 已公证，无需 `xattr` |
| `micyou` | GitHub `:github_latest` | arm64 | adhoc，需 `xattr` |
| `mygo-music` | GitHub `:github_latest` | arm64，macOS 13+ | arm64 构建 |
| `bageshuo` | 官方 `latest.json` + `:json` | universal，macOS 11+ | 已公证，`auto_updates true` |
| `pi-web` | GitHub `:github_latest` | arm64，macOS 13.5+ | adhoc，`xattr`，`auto_updates true`，不 zap 共享的 `~/.pi/agent` |
| `hongguo-player` | GitHub `:github_latest` | arm64 | 未签名，`xattr`，`auto_updates true`，数据目录 `~/Library/Application Support/hgplayer` |

### 5. 运行检查（必须全部通过）

连续、顺序执行，不要并行跑多个 `brew` 命令（会触发 Homebrew Bundler 临时目录竞争）：

```bash
cd /Users/volta/Projects/homebrew-mytap
export https_proxy=http://127.0.0.1:7890 http_proxy=http://127.0.0.1:7890 all_proxy=http://127.0.0.1:7890
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1

brew style Casks/修改的cask.rb
brew audit --strict --tap=orkady/mytap
brew audit --strict --online --cask orkady/mytap/修改的cask
brew livecheck --cask orkady/mytap/修改的cask
```

- `brew audit --strict --online` 会实际下载安装包，可能较慢；它还会检查 URL 可访问性、
  校验值和 cask 规范。
- 最后一条 `livecheck` 应显示新版：`新版本 ==> 新版本`。
- 同时改了 README 时，确认表格版本描述、平台说明和特殊行为备注没有过期。
- `brew audit --strict --tap=orkady/mytap` 通过时通常没有输出，这是正常的。
- `brew style` 报错不要忽略；`strategy :sparkle` 使用 block 时 Style/SymbolProc 会要求写成
  `strategy :sparkle, &:short_version`。

### 6. 提交、推送、汇报

```bash
cd /Users/volta/Projects/homebrew-mytap
git fetch origin
git rev-list --count HEAD..origin/main   # 应为 0；若非 0 先查看并整合远端提交
git status --short
git diff --check
git add -- Casks/修改的cask.rb README.md
git commit -m "Update xxx to 新版本"
git push origin main
git rev-parse HEAD
git ls-remote origin refs/heads/main
```

确认本地 `HEAD` 与 `ls-remote` 输出一致，清理 /tmp 临时文件，然后简要汇报：

- 哪些软件从什么版本更新到什么版本；
- 每个 cask 的 `style` / `audit` / `livecheck` 是否通过；
- commit 哈希，以及是否有未验证或需要用户注意的点。

## 常见任务 B：新增一个 cask

先尽量从上游查清事实，只在关键决策确实不明确时向用户提问（例如是否只支持
Apple Silicon、是否收录某个发行渠道、是否清理某个共享数据目录）。不要为了问而问，
也不要在未核实的情况下编造 bundle ID、下载地址或签名状态。

### 1. 收集信息

至少确认：

- 应用名称、cask token（小写连字符，如 `hongguo-player`）、官网/仓库；
- 最新版本的稳定下载 URL（固定版本或可预测模板），以及版本信息源；
- 安装包格式（zip / dmg / tar.gz / pkg）和其中 `.app` 的真实名称；
- 支持架构（arm64 / x86_64 / universal）和最低系统版本；
- 应用是否支持自更新（决定是否写 `auto_updates true`）；
- bundle ID、是否签名/公证、是否必须 `xattr -cr`；
- 用户数据路径（仅用于 `zap trash`，不要把用户导出目录或共享目录误列进去）。

可以用 `curl` 查看 GitHub API、官网下载页、Sparkle appcast、JSON 更新接口。
下载候选包到 `/tmp`，用上面的 `plutil`、`lipo`、`codesign`、`spctl` 命令确认包内容。

### 2. 写 cask

参考 `Casks/` 中最接近的分发/签名模式，保持仓库既有字段顺序和风格。常见骨架：

```ruby
cask "token" do
  version "x.y.z"
  sha256 "实际下载并计算的 64 位 sha256"

  url "https://.../#{version}/..."
  name "应用显示名"
  desc "一句话英文描述"
  homepage "https://..."

  livecheck do
    url "https://..."
    strategy :github_latest # 或 :json / :sparkle 等，按上游实际来源选择
  end

  auto_updates true # 仅当应用自己会更新时保留
  depends_on arch: :arm64 # 按实际支持架构决定
  depends_on :macos       # 或具体 macOS 版本

  app "应用名.app"

  # 仅在未签名/adhoc/未公证且会导致 Gatekeeper 阻止启动时使用：
  postflight_steps do
    run "xattr", args: ["-cr", "/Applications/应用名.app"]
  end

  uninstall quit: "bundle.id"

  zap trash: [
    "~/Library/Application Support/...",
    "~/Library/Caches/...",
    "~/Library/Logs/...",
    "~/Library/Preferences/....plist",
    "~/Library/Saved Application State/....savedState",
  ]
end
```

注意：

- `livecheck` 的 URL 要写上游实际能返回版本信息的页面/文件；GitHub 策略用网页
  `releases/latest`，不要用 API URL。
- 没有可靠版本信息源时，先向用户说明并确认处理方式，不要随便写 `skip` 或假 URL。
- `zap` 必须基于实际 bundle ID 或官方说明；不确定的路径不要写进去。不要清理
  用户主动导出的文档/录音、其他工具共用目录（例如 `pi-web` 的 `~/.pi/agent`）。
- 若安装包名含空格或中文，注意 URL 编码、`app` 路径和 postflight 路径引用。
- 新增 cask 后更新 `README.md` 的收录表格；如果引入了新的分发/签名模式，也更新
  README 里的说明段落和差异表。

### 3. 检查并提交

同任务 A：先跑

```bash
brew style Casks/新cask.rb
brew audit --strict --tap=orkady/mytap
brew audit --strict --online --cask orkady/mytap/新cask
brew livecheck --cask orkady/mytap/新cask
```

全部通过后，`git add` 新 cask（以及 README 等本次改动），提交信息如
`Add my-app cask`，推送并确认远端哈希一致。

## 常见坑

- 并行执行多个 `brew` 命令可能因 Homebrew Bundler 清理临时目录而报
  `sorbet-static-and-runtime` 相关错误；改为顺序执行。
- `brew audit --strict --tap=orkady/mytap` 不要漏掉 `--tap=`，否则找不到本 tap 的 cask。
- `brew livecheck` 和下载都必须走代理环境变量；只设置系统代理不一定会被 Ruby 读取。
- GitHub Release 下载链接会重定向到带临时签名的 `release-assets.githubusercontent.com`，
  使用 `curl -L`，不要把重定向后的临时 URL 写进 cask。
- 不能只看文件名猜版本/架构；必须解包看 `Info.plist` 和可执行文件 `lipo` 输出。
- `auto_updates true` 只是告诉 Homebrew 该应用会自己更新；不会替应用打开自更新开关，
  也不会让 Homebrew 跳过 cask 的版本/哈希维护。
- 修改已推送的 cask 时不要删除旧用户数据；`zap` 仅在显式 `brew uninstall --zap` 时生效。
- 任务完成后删除 `/tmp` 下载文件和解包目录，避免占用大量磁盘。
