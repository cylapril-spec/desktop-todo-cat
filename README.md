# 🐱 待办小猫 · Desktop Todo Cat

一个挂在 macOS 桌面上的待办浮窗，配一只会回应你的像素小猫，并与苹果日历双向同步。

**介绍页（GitHub Pages）：** https://cylapril-spec.github.io/desktop-todo-cat/

**仓库地址：** https://github.com/cylapril-spec/desktop-todo-cat

> 界面预览、应用与 Skill 的下载都在介绍页里，点开即可看到。

## ✨ 功能

- **桌面置顶浮窗** — 半透明面板永远浮在最上层，可拖动；双击标题「Today」收起。
- **像素小猫陪伴** — 犯困 / 专注 / 开心 / 庆祝四种心情，完成待办会蹦跳、吐舌、冒爱心，点它还有随机回应。
- **苹果日历双向同步** — 自动创建「WorkBuddy 待办」日历；桌面改动写回日历，日历里新建日程约 10 秒内同步到挂件。
- **今天 + 未完成** — 展示今天的待办并保留之前未完成事项，彩色卡片、完成划线、右键编辑/删除。
- **快捷添加** — `workbuddy-todo://add?title=买牛奶` 可直接新增待办。

## 🚀 安装

### 方式一：用 Agent Skills 让 AI 帮你装（推荐）

这个 Skill 遵循 [Agent Skills 开放标准](https://agentskills.io)，`SKILL.md` 只使用标准的 `name`/`description` 字段，脚本与源码也不绑定任何特定 AI。在[介绍页](https://cylapril-spec.github.io/desktop-todo-cat/)点「⬇ 下载 Skill 包」，或直接把本仓库的 [`skills/desktop-todo-cat/`](skills/desktop-todo-cat/) 整个目录放进你所用工具的 skills 目录：

| 工具 | 用户级 skills 目录 | 触发方式 |
| --- | --- | --- |
| Claude Code | `~/.claude/skills/` | `/desktop-todo-cat` |
| OpenAI Codex | `~/.agents/skills/` | `$desktop-todo-cat` |
| Cursor | `~/.cursor/skills/`（也读 `~/.agents/skills/`） | `/desktop-todo-cat` |
| GitHub Copilot / VS Code | `~/.copilot/skills/`（项目级 `.github/skills/`） | 自然语言 |
| Gemini CLI | `~/.gemini/skills/`（也读 `~/.agents/skills/`） | 自然语言 |
| WorkBuddy | `~/.workbuddy/skills/` | 说「安装桌面待办小猫」 |

`~/.agents/skills/` 是多数工具共用的目录，Claude Code 可软链过去。放好后重启工具，说一句「安装桌面待办小猫」，AI 会用内置源码在本机编译出 `.app`、装到「应用程序」并启动。要求 macOS 13+ 且已安装 Swift 编译器（`xcode-select --install`）。

### 方式二：直接跑安装脚本（最通用）

不装 Skill 也可以。任何能执行终端命令的 AI，或你自己在终端里：

```bash
cd skills/desktop-todo-cat
bash scripts/install.sh
```

脚本依次做环境检查 → 编译 → 安装 → 启动，目标目录默认是 `/Applications`，也可作为参数传入（例如 `bash scripts/install.sh "$HOME/Applications"`）。

### 方式三：直接下载应用

在介绍页点「⬇ 下载 WorkBuddyTodo.app」，解压后把 `WorkBuddyTodo.app` 拖到「应用程序」，双击运行。首次请在系统弹窗中允许日历权限。

### 方式四：从源码构建

要求 macOS 13+、Swift 5.8+：

```bash
cd skills/desktop-todo-cat/assets/app
zsh build.sh
open WorkBuddyTodo.app
```

## 🧩 仓库结构

```
.
├── index.html                    # 介绍页（GitHub Pages 首页）
├── assets/
│   └── bundles.js                # 自包含资源（展示图 + 两个 zip 的 base64）
├── restore-assets.sh             # 可选：从 bundles.js 还原二进制文件
├── skills/
│   └── desktop-todo-cat/         # Skill 源码（Agent Skills 开放标准，可直接安装）
│       ├── SKILL.md
│       ├── scripts/install.sh
│       └── assets/app/           # Swift 源码 + plist + build.sh
└── README.md
```

仓库以纯文本方式发布，不依赖二进制文件：介绍页的图与下载由 `assets/bundles.js` 在浏览器端解码生成。若需要本地拿到原始文件，运行：

```bash
zsh restore-assets.sh
```

## 📄 许可

MIT（可按需修改）。
