<p align="center">
  <img src="Assets/Moonwake.png" width="82" alt="Moonwake 月牙星标">
</p>

<h1 align="center">Moonwake</h1>

<p align="center">
  为 Mac 上的 ChatGPT 加一段银白色开场，留一片会呼吸的月光湖。<br>
  <a href="https://github.com/Dai5297/Moonwake/releases/latest">下载 macOS 版</a> ·
  <a href="https://github.com/Dai5297/Moonwake/releases/download/v0.1.0/Moonwake-preview.mp4">15 秒有声预览</a> ·
  <a href="Docs/README.en.md">English</a>
</p>

![月光湖、极光与银甲龙娘在深色底上的合成预览](Docs/lake.jpg)

Moonwake 是两个可单独使用的 macOS 菜单栏应用。**Launch** 在 ChatGPT 冷启动时播放全屏动画。**Lake** 在聊天窗口前方叠加可穿透点击的动态场景。两个应用都使用本地资源，独立于 ChatGPT 运行。

| Moonwake Launch | Moonwake Lake |
| --- | --- |
| ![粒子汇聚到龙娘手中](Docs/opening.jpg) | ![月光湖场景](Docs/lake.jpg) |
| 银白粒子、手部动作、冰蓝光环、底部进度条与英文问候 | 左侧月光与涟漪、右侧银甲龙娘、鼠标附近自动淡化 |

## 开始使用

1. 准备一台 Apple 芯片 Mac，安装与系统兼容的 ChatGPT 桌面应用。Moonwake 的编译目标为 macOS 13 及以上，适配的应用标识为 `com.openai.codex`。
2. 从 [Releases](https://github.com/Dai5297/Moonwake/releases/latest) 获取 `Moonwake-macOS-arm64.zip`，解压后将需要的应用移入「应用程序」。发布包使用本地临时签名，未经 Apple 公证。若系统阻止打开，可按下方说明自行构建。
3. 打开 **Moonwake Launch**。首次手动启动会尝试打开 ChatGPT。菜单栏出现星光图标后，直接启动 ChatGPT 也会触发动画。可在菜单中选择「登录 Mac 后自动待命」，登录时只启动助手。
4. 需要月光湖时，另外打开 **Moonwake Lake**，把 ChatGPT 切到前台。月亮菜单提供四档强度、暂停、大幅构图、全窗月光湖与星轨、半透明白雾、鼠标附近淡化等选项。

**只在新进程启动时播放。** 关窗、最小化、切换桌面或从后台唤回都不会重播。要重新体验，请先用 ⌘Q 完全退出 ChatGPT，保留 Launch 待命，再打开 ChatGPT。若运行着其他版本的动画助手，请先自行退出旧助手以免画面重叠。

| 操作 | 效果 |
| --- | --- |
| Esc、空格、回车或单击 | 跳过开场 |
| M | 切换并记住静音状态 |
| 星光菜单 → 设置本地昵称 | 最多 24 个字符，清空后恢复默认问候 |
| 月亮菜单 → 隐藏背景 | 暂时隐藏场景，保留助手 |

## 欢迎语与衔接

<p align="center"><img src="Docs/welcome.jpg" width="540" alt="Moonwake · Welcome back"></p>

默认显示并朗读 **Welcome back**。设置昵称后，画面会显示 **Welcome back, Luna** 这样的问候。昵称只保存在本机偏好设置中，配音保持通用版。片尾的月牙星标沿弧线缩小，飞向聊天窗口左上角。落点由窗口边界估算，侧栏折叠或界面更新可能造成偏移。没有找到同屏主窗口时，动画会直接淡出。

## 动态背景与隐私

- 场景是独立的透明面板，叠在窗口上方。深浅主题、弹窗和窗口大小都会影响观感。文字不够清晰时，可以改用「轻柔」或关闭白雾。
- 助手通过系统的进程与窗口信息判断位置和前台状态。Lake 读取指针位置以淡化局部画面。整个过程无需读取聊天内容、截屏或连接网络。
- 角色与湖面按每秒 15 帧循环。指针遮罩单独刷新。切换到其他应用、最小化窗口或屏幕休眠时隐藏场景。Lake 会跟随系统的「减弱动态效果」暂停场景动画。
- 要卸载，先在星光菜单取消登录待命，从两个菜单分别退出，再移除对应应用。自动待命仅适用于 Launch。

## 两套宠物素材

| 银甲龙娘 | 白发紫瞳小龙娘 |
| :---: | :---: |
| ![银甲宠物动作](Docs/silver.gif) | ![白发小龙娘动作](Docs/companion.gif) |
| [Silver.png](Assets/Silver.png) | [Companion.png](Assets/Companion.png) |

两张透明 PNG 精灵表可以单独复用。每张 1536 × 2288 像素，8 列 11 行，每格 192 × 208 像素。各行有效帧数依次为 `6, 8, 8, 4, 5, 8, 6, 6, 6, 8, 8`。安装 Moonwake 不会改动已有宠物设置。

## 从源码构建

需要 Apple 芯片 Mac、带 macOS 14 或更新 SDK 的 Xcode Command Line Tools，以及启用 libx264 的 FFmpeg。可用 `xcode-select --install` 安装命令行工具。若已安装 Homebrew，可运行 `brew install ffmpeg`。

```bash
git clone https://github.com/Dai5297/Moonwake.git
cd Moonwake
bash Scripts/build.sh
open dist
```

首次构建会在本地渲染 618 帧开场和 180 帧循环背景。后续构建按输入文件时间复用缓存。构建会自动执行逻辑测试、校验资源和签名，输出两个独立的应用包。

| 路径或命令 | 用途 |
| --- | --- |
| [Sources/Launch](Sources/Launch) | 进程事件、播放控制、欢迎语、进度条与转场 |
| [Sources/Lake](Sources/Lake) | 窗口跟踪、手绘场景合成、指针遮罩与帧解码 |
| [Render](Render) | C++ 粒子系统、角色骨骼动作、头发与光效 |
| `bash Scripts/test.sh` | 单独运行冷启动、昵称和多屏轨迹测试 |
| `bash Scripts/render.sh` | 强制重新渲染两段媒体，可加参数 `opening` 或 `lake` |
| `bash Scripts/preview.sh` | 构建后离屏生成预览视频和文档配图，使用深色示意底板 |
| `bash Scripts/package.sh` | 构建、打包、解压复测，在 `.build/` 输出 ZIP 和 SHA-256 校验文件 |

## 许可与署名

源代码采用 [MIT](LICENSE)。原创图标、插画、宠物精灵表、音频和渲染预览采用 [CC BY 4.0](Assets/LICENSE.md)，可按许可署名复用和改编。部分素材使用生成式工具制作。署名示例见 [素材许可说明](Assets/LICENSE.md)。

Moonwake 是独立社区项目。ChatGPT 和 OpenAI 名称仅用于说明兼容性。本项目与 OpenAI 无隶属关系，也未获其背书。
