# iPhone 真机运行测试与验证

本工程通过 XcodeGen 生成（`project.yml`），已内置：

- `SolitaireGameTests`：单元测试（游戏引擎规则、统计逻辑），可运行在真机或模拟器
- `SolitaireGameUITests`：UI 测试（启动、翻牌、工具栏、Tab 导航），可运行在真机或模拟器
- `SolitaireGame_iOS` scheme：包含上述两个测试 target，供 Xcode 真机一键运行与测试

## 一、环境要求

- macOS + Xcode 15 或更高版本
- 一台 iPhone（系统 iOS 17+），通过 USB 数据线连接 Mac
- 一个 Apple ID（免费个人团队即可，无需付费开发者账号）

## 二、首次连接准备

1. 用数据线连接 iPhone 到 Mac，在 iPhone 上点击「信任此电脑」并输入锁屏密码。
2. iPhone 上开启「开发者模式」：`设置 → 隐私与安全性 → 开发者模式`（iOS 16+ 首次连接 Xcode 后会出现该选项）。
3. 在终端确认设备被识别：

   ```sh
   xcrun devicectl list devices
   ```

   或：

   ```sh
   xcrun xctrace list devices
   ```

## 三、签名配置

### 方式 A：Xcode 界面（推荐）

1. `open SolitaireGame.xcodeproj`
2. 选中 `SolitaireGame_iOS` target → `Signing & Capabilities`
3. 勾选 `Automatically manage signing`，`Team` 选择你的个人团队
4. 首次运行若提示证书信任，在 `钥匙串访问` 中信任 Apple Development 证书

### 方式 B：命令行

```sh
xcodebuild build \
  -project SolitaireGame.xcodeproj \
  -scheme SolitaireGame_iOS \
  -destination 'platform=iOS,id=<设备UDID>' \
  DEVELOPMENT_TEAM=<你的TeamID> \
  -allowProvisioningUpdates
```

## 四、真机运行

1. 在 Xcode 顶部选择 scheme：`SolitaireGame_iOS`
2. Destination 选择已连接的 iPhone（而非 Simulator）
3. 点击 `Run`（⌘R），等待安装并启动

## 五、真机测试

### Xcode 界面

- 运行全部测试（单元测试 + UI 测试）：`⌘U`，或 `Product → Test`
- 只跑单元测试：`Test Navigator` 中只勾选 `SolitaireGameTests`
- 只跑 UI 测试：`Test Navigator` 中只勾选 `SolitaireGameUITests`

### 命令行

```sh
# 单元测试（真机）
xcodebuild test \
  -project SolitaireGame.xcodeproj \
  -scheme SolitaireGame_iOS \
  -destination 'platform=iOS,id=<设备UDID>' \
  -only-testing:SolitaireGameTests \
  -allowProvisioningUpdates

# UI 测试（真机，测试期间请保持屏幕常亮、勿锁屏）
xcodebuild test \
  -project SolitaireGame.xcodeproj \
  -scheme SolitaireGame_iOS \
  -destination 'platform=iOS,id=<设备UDID>' \
  -only-testing:SolitaireGameUITests \
  -allowProvisioningUpdates
```

> 提示：UI 测试通过 `--ui-testing` 启动参数使用默认设置，避免真机上已保存的游戏设置影响断言。

## 六、手动验证清单

| 项目 | 操作 | 预期结果 |
| --- | --- | --- |
| 新游戏 | 点击工具栏「新游戏」 | 弹出确认后重新发牌，7 列牌堆正确 |
| 翻牌 | 点击牌堆 | 每次按设置翻 1 张或 3 张，废牌区显示正面牌 |
| 回收牌堆 | 牌堆清空后继续点击 | 废牌区倒序回收为背面牌堆 |
| 叠牌规则 | 拖拽/点击移动 | 红黑交替、点数递减、空列只能放 K |
| 双击归位 | 双击可移动的牌 | 自动进入对应基础牌堆 |
| 撤销 | 点击「撤销」 | 状态、得分、步数回退到上一步 |
| 自动完成 | 点击「自动完成」 | 仅当牌堆和废牌区为空时可触发 |
| 胜利结算 | 完成全部 52 张牌 | 出现胜利动画，得分/用时/步数正确 |
| 统计持久化 | 胜利后查看「统计」 | 总场次、胜率、最高分、最佳用时更新 |
| 设置持久化 | 修改翻牌模式/音效/撤销 | 杀掉 App 重开后设置保留 |
| 横竖屏 | 旋转设备 | 界面自适应，不遮挡、不崩溃 |
| 后台恢复 | 切到后台再返回 | 计时器继续计时，状态不丢失 |

## 七、常见问题

| 问题 | 处理 |
| --- | --- |
| `Could not find device` | 确认数据线连接且 iPhone 已信任电脑，重新 `xcrun devicectl list devices` |
| 签名报错 `No profiles for ...` | 检查 `Signing & Capabilities` 中 Team 已选择；命令行加 `-allowProvisioningUpdates` |
| 提示「开发者模式未开启」 | 在 iPhone `设置 → 隐私与安全性 → 开发者模式` 开启后重启 |
| UI 测试点击无响应 | 测试期间关闭 iPhone 自动锁屏，避免锁屏导致会话中断 |
| 免费账号 7 天到期 | 重新在 Xcode 中运行一次即可自动刷新描述文件 |
