# 微信多开工具-个人用

双开微信，一个生活微信，一个工作微信。

使用 PlistBuddy 实现，实现原理见后文，工作微信的应用名为 work-wechat。

目前仅在 Mid 2015 和 m3 机型和 4.x + 版本的桌面端微信上测试过。



## 用法

```sh
./another-wechat                      # 安装（若尚未安装）并启动工作微信
./another-wechat install              # 只安装
./another-wechat install --force      # 重建（需先退出工作微信）
./another-wechat launch               # 只启动
./another-wechat status               # 查看安装与运行状态
./another-wechat uninstall            # 删除工作微信，保留聊天数据
./another-wechat uninstall --purge    # 连工作微信的数据一起删除
```

想在任何目录直接使用：

```sh
./install.sh               # 安装到 /usr/local/bin/another-wechat（不可写时安装到 ~/.local/bin/another-wechat）
```

## 手动安装（一行命令）

安装 `another-wechat` 并顺便生成工作微信（等价于安装命令后执行 `another-wechat install`）：

```sh
curl -fsSL https://raw.githubusercontent.com/LamentWy/muti-wechat/main/install.sh | bash -s -- --with-app
```

只安装 `another-wechat` 命令本身（不复制微信）：

```sh
curl -fsSL https://raw.githubusercontent.com/LamentWy/muti-wechat/main/install.sh | bash
```

如果连不上 GitHub，但能通过其他方式拿到 `install.sh`：把 `install.sh` 和 `another-wechat` 放在同一目录后执行：

```sh
bash install.sh --with-app
```

## 复制给 Agent 自动安装

把下面这段内容整段复制给 agent（Claude Code、Codex、opencode 等），它会在本机完成安装：

```text
请在这台 Mac 上帮我自动安装「微信多开工具 another-wechat」，按以下步骤执行：

1. 运行命令安装 another-wechat 命令本身：
   curl -fsSL https://raw.githubusercontent.com/LamentWy/muti-wechat/main/install.sh | bash
   记下输出里的安装路径；如果该目录不在 PATH 中，后续命令改用该绝对路径。
2. 运行 `another-wechat install`（或绝对路径）安装工作微信。
3. 运行 `another-wechat status` 检查并汇报：another-wechat 安装路径、工作微信是否已安装，以及数据目录。

约束：
- 仅支持 macOS，且必须先存在 /Applications/WeChat.app；如果不存在，请停止并告诉我。
- 不要修改或删除原版 /Applications/WeChat.app。
- 不要使用 `--force` 或 `--purge`，除非我明确要求。
- 如果 `another-wechat status` 显示工作微信已安装，不要重新复制，直接汇报状态。
- 任何步骤失败就停止并说明原因，不要猜测或绕过。
```

## 它做了什么

1. 用 `cp -cR`（APFS clone，1.4G 也只需要不到一秒）把
   `/Applications/WeChat.app` 复制为 `/Applications/WeChat-Work.app`；
2. 用 `PlistBuddy` 把 `CFBundleIdentifier` 改成
   `com.tencent.xinWeChat.work`，把 `CFBundleName` / `CFBundleDisplayName`
   （包括 `en` / `zh-Hans` / `zh-Hant` 各语言的 `InfoPlist.strings`）改成
   `work-wechat`；
3. 清掉 quarantine，移除 ad-hoc 签名不能携带的团队绑定 entitlements
   （`com.apple.application-identifier`、`com.apple.developer.team-identifier`），
   保留沙盒/摄像头/麦克风等其余 entitlements，并加入
   `com.apple.security.cs.disable-library-validation`（允许 ad-hoc 主程序加载腾讯签名的框架），
   再用 `codesign --sign -` ad-hoc 重签。

独立 bundle id 让两份微信各自使用自己的沙盒数据目录
（`~/Library/Containers/com.tencent.xinWeChat.work`），所以可以同时登录两个账号。

## 注意

- 首次启动工作微信需要扫码登录。
- 工作微信会跟随本机 `/Applications/WeChat.app` 的版本号：本机微信更新后，
  重新运行 `another-wechat install`（或 `./another-wechat`）会自动按新版重建；如果提示工作微信正在运行，
  先退出它再执行。聊天数据在独立容器里，不会被清掉。
- 如果原版微信本身就提示版本过低，请先把原版微信升级到最新版，再重新运行 `another-wechat install`。
- macOS 26/27 上如果旧版重签后的工作微信出现「应用程序无法打开」、
  `Launchd job spawn failed`，或 dyld 报 `different Team IDs`，更新 `another-wechat` 后重新运行
  `another-wechat install` 会自动检测旧签名并重建。
- 重签后系统会把它当成新的 app，麦克风和摄像头等权限需要重新授权一次。
