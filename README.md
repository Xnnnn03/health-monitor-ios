# 健康监测 · iOS 原生版

这是「健康监测」的 iOS 原生实现，SwiftUI 写的，不依赖任何第三方库。功能对齐 Android 版 v1.8：健康分、记录、趋势、周报、自动计步、摄像头测心率、久坐提醒。

因为 iOS 必须用 Mac 编译，这里用 **GitHub Actions 的 macOS 机器云编译**，你在 Windows 上也能拿到 ipa，再用 Sideloadly 用你自己的 Apple ID 自签装进 iPhone。

---

## 一、整体流程（约 15 分钟）

```
上传代码到 GitHub → Actions 自动编译 → 下载 ipa → Sideloadly 签名装到 iPhone
```

### 第 1 步：建仓库并上传

1. 打开 <https://github.com/new>，新建一个仓库，名字随意（例如 `health-monitor-ios`）
2. 选 **Public**（私有仓库也能用，但 macOS 机器消耗的免费额度是 10 倍，公开仓库完全免费）
3. 不要勾选 "Add a README file"，直接 Create
4. 在新仓库页面点 **uploading an existing file**，把本文件夹里的**全部内容**拖进去：
   - `project.yml`
   - `HealthMonitor/` 整个文件夹
   - `.github/` 整个文件夹（这个必须有，不然不会自动编译）
   - `README.md`
5. 点 **Commit changes**

> `.github` 是点开头的文件夹，Windows 资源管理器里可能显示不出来。如果拖拽时漏了它，可以手动 Create new file，文件名填 `.github/workflows/ios.yml`，把本地那个文件的内容粘进去。

### 第 2 步：等 Actions 编译

1. 进仓库点顶部的 **Actions** 标签
2. 应该能看到 `build-ipa` 正在跑（黄色圆点），等 3–6 分钟变成绿色 ✓
3. 点进这次运行，页面底部 **Artifacts** 里下载 `HealthMonitor-ipa`，解压得到 `HealthMonitor.ipa`

> 如果 Actions 页面提示要启用 workflow，点一下 "I understand my workflows, go ahead and enable them"。

### 第 3 步：装进 iPhone

Windows 上用 **Sideloadly**（免费）：

1. 先在 Windows 装 **iTunes**（微软商店版即可）和 **iCloud**，Sideloadly 靠它们和 iPhone 通信
2. 下载安装 Sideloadly：<https://sideloadly.io/>
3. iPhone 用数据线连电脑，手机上点"信任此电脑"
4. 打开 Sideloadly，把 `HealthMonitor.ipa` 拖进去
5. **Apple ID** 填你自己的 Apple ID（普通账号就行，不用付费）
6. 点 Start，输入 Apple ID 密码（如果开了双重验证，要填 App 专用密码，Sideloadly 会提示怎么生成）
7. 装完后在 iPhone 上：**设置 → 通用 → VPN 与设备管理 → 开发者 App**，点你的 Apple ID，选"信任"
8. 回桌面点开「健康监测」，首次会依次问：运动与健身、相机、通知 —— 都点允许

---

## 二、免费签名的限制（重要）

用免费 Apple ID 自签，有三条硬限制，不是这个 App 的问题，是苹果的规则：

| 限制 | 说明 |
|---|---|
| **7 天有效** | 装好后 7 天到期，App 打不开。重新用 Sideloadly 点一次 Start 即可续 7 天，数据不会丢 |
| **最多 3 个 App** | 同一个 Apple ID 同时最多签 3 个自签应用 |
| **不能用 HealthKit** | 免费账号的描述文件不含 HealthKit 权限。所以本工程**没有用 HealthKit**，计步走系统的 CMPedometer，心率走摄像头 PPG，都不需要特殊权限 |

如果你有付费开发者账号（99 美元/年），可以在 Xcode 里给 target 打开 HealthKit capability，就能顺带读 Apple Watch 的心率和睡眠。代码里 `Info.plist` 已经预留了 HealthKit 的权限说明文案。

---

## 三、有 Mac 的话

```bash
brew install xcodegen
cd 本目录
xcodegen generate
open HealthMonitor.xcodeproj
```

Xcode 里选你的 Team，连上 iPhone，⌘R 直接跑到手机上。这种方式不用 7 天重签（付费账号签的能跑 1 年）。

---

## 四、目录结构

```
project.yml                     XcodeGen 配置（生成 .xcodeproj）
.github/workflows/ios.yml       GitHub Actions 云编译脚本
HealthMonitor/
├── Models.swift                数据模型、健康分算法、日期工具
├── Store.swift                 本地存储（JSON 落盘）、日聚合、周报统计
├── Sensors.swift               计步（CMPedometer）、心率（摄像头 PPG + 频域分析）
├── Reminders.swift             久坐提醒（本地通知，按工作时段排时刻）
├── Theme.swift                 配色、卡片、环形进度等通用组件
├── ContentView.swift           Tab 框架 + 首页
├── LogView.swift               记录页 + 各类记录表单
├── TrendView.swift             趋势页 + 周报页
├── MeView.swift                我的（档案、目标、提醒设置、数据导出）
├── HeartRateView.swift         摄像头测心率界面
└── Assets.xcassets/            App 图标
```

## 五、功能与实现

| 功能 | 实现方式 |
|---|---|
| 健康分 | 步数 28%、睡眠 26%、饮水 20%、运动 16% 加权，权重按已记录项归一化，再减不适扣分（轻 3 / 中 7 / 重 12），下限 30 分 |
| 自动计步 | CMPedometer 读当天步数，另补最近 7 天历史；手记步数与自动步数取较大值，不叠加 |
| 测心率 | 后置摄像头 + 闪光灯常亮，取画面中心区域亮度均值，5 秒预热 + 17 秒采样，去趋势 + 汉宁窗 + 0.75–3.2Hz 扫频找主峰 |
| 久坐提醒 | 按"工作时段 + 间隔"算出每天固定时刻，为每个时刻建一条每日重复的本地通知 |
| 周报 | 近 7 天平均健康分、与上周对比、体重变化、日均步数、运动时长、平均睡眠、饮水达标天数，可复制文字摘要 |
| 数据存储 | 全部存在 App 沙盒的 `health.json`，不上传任何服务器 |

## 六、已知限制

- 摄像头测心率依赖手指遮光，手指凉或漏光会测不准，多测两次取常见值
- iOS 后台不允许 App 常驻，计步数据靠系统计步器，你打开 App 时会刷新，后台不耗电
- 本地通知在"低电量模式"下可能延迟几分钟
- 免费签名 7 天到期，属于正常现象
