---
name: vibe-learning
description: 打开 Vibe Learning：一个在本机网页里学东西的小程序，问一句，AI 边讲边画一张图讲给你听。用户说「/vibe-learning」「打开 Vibe Learning」「打开学习页」「我想学 X」「用 Vibe Learning 学 X」「Vibe Learning 怎么用」「更新 Vibe Learning」「让 Vibe Learning 能读我电脑上的文件」「Vibe Learning 打不开 / 报错」「卸载 Vibe Learning」时使用。
---

# Vibe Learning（WorkBuddy 版）

这个 skill 所在的文件夹（上面写的 Base directory，一般是 `~/.workbuddy/skills/vibe-learning`）就是整个程序。学是在浏览器的网页里学，WorkBuddy 只负责打开、更新、修问题。跟用户说话用中文、用大白话，不讲技术细节，除非他问。

下面的命令里，`$VL` 指这个文件夹。

## 打开

```
open -a "Vibe Learning"
```

它会在后台开好本机服务（`http://127.0.0.1:4178`），再在浏览器里打开首页。找不到这个应用，运行 `node "$VL/setup.mjs"` 重新做图标、打开首页（没有 `node` 命令，就用 `~/.vibe-learning/_node/bin/node`）。

打开以后，用一两句话告诉他首页在浏览器里开好了。他是第一次用、或者问怎么用，照下面「怎么用」讲给他。

## 我想学 X

先照「打开」把服务开起来，等 `curl -s --noproxy '*' http://127.0.0.1:4178/__vl` 有回应，再替他开一个项目（`<他的原话>` 照原样放进 JSON）：

```
curl -s --noproxy '*' -X POST -H 'Content-Type: application/json' -H 'Origin: http://127.0.0.1:4178' -d '{"q":"<他的原话>"}' http://127.0.0.1:4178/api/new
```

拿到 `slug` 后运行 `open "http://127.0.0.1:4178/<slug>/?ask=<他的原话，URL 编码>"`，页面会自己开始回答这句话。告诉他回答在浏览器里。

## 怎么用（讲给他听）

- 在首页写一句想学的东西，按回车。AI 一边讲一边画图；有先后的事，图会分几页，点「下一步」往下翻。
- 哪一段没看懂，用鼠标选中它，点「问 WorkBuddy」，问答会挂在旁边；还能在旁边接着追问，或者点开成一整页。
- 想看看自己懂没懂：鼠标移到回答上，点右上角的复述图标，用自己的话讲一遍，AI 会把他讲的画出来、帮他改对。改好的图能收进首页的「思维模型」。
- 回答问题优先用本机的 WorkBuddy Code CLI（`codebuddy`，要先在终端登录一次 WorkBuddy / 腾讯云 CodeBuddy 账号）；这台电脑没装 `codebuddy` 时用 Claude Code（`claude -p`）。学习记录只存在这台电脑的 `~/.vibe-learning/` 里。

## 更新

```
bash "$VL/install.sh"
```

会从装的时候记下的源文件夹（`~/.vibe-learning/.source`）重新复制一份、重新做图标、重启服务，学习记录不动。跑完把最后那段「装好了」的话照着告诉他。

## 让它能读电脑上的文件

页面上的 AI 默认只读得到每个学习项目自己的文件夹。例外：使用 **Antigravity（`agy`）** 后端时，因 `agy` 的 `--settings` 规则中 `deny` 永远覆盖 `allow` 且未命中 `deny` 的读写会被放行，目前只能做到「禁止终端命令、禁止改写 `topic.json`/`data/`/`media/`/`source/` 与项目内非 `files/` 项、禁止读写 `~/.vibe-learning` 其他兄弟项目及敏感凭据/配置目录与 shell 启动文件 + 提示词约束」，**并非对任意项目外路径的硬隔离**；需要更强隔离时可切换到 `workbuddy` / `codex` / `claude`，或仅使用无工具问答。他想让它讲自己电脑上的代码、软件、设置时，先用一句话说清：打开以后它能读这台电脑上的所有文件；它也会上网查资料，网页里万一藏着骗 AI 的话，可能被骗去读私人文件。他同意了，在 `~/.vibe-learning/settings.json` 里写 `{"readAnywhere": true}`（文件已经有别的内容就只加这一项），下一次提问起生效。想关掉，删掉这一项。

## 换用哪个 AI

- 默认按 `codebuddy`（WorkBuddy）→ `codex`（Codex）→ `agy`（Antigravity）→ `claude`（Claude Code）自动检测。
- 想固定其中一个，在 `~/.vibe-learning/settings.json` 里写 `{"backend": "workbuddy"}`（可选 `workbuddy`、`codex`、`agy`、`claude`；旧字段 `agent` 也兼容），下一次提问起生效；也可用环境变量 `VIBE_LEARNING_BACKEND` 覆盖。
- 各后端可选模型 / 思考力度字段：`workbuddyModel` / `workbuddyEffort`、`codexModel` / `codexEffort`（也兼容 `model` / `effort`）、`agyModel` / `agyEffort`（默认 `gemini-helium-low`）。
- 用 WorkBuddy 时，如果页面提示没登录：在后台运行 `python3 "<技能目录>/login-workbuddy.py"`，把输出的登录链接发给用户让他在浏览器点授权；登录成功后脚本会自己干净退出并写好 Vibe Learning 专用凭据。不要直接让他开普通 `codebuddy` 登录——那样登录窗口常驻后台，会和 Vibe Learning 的进程并发刷新令牌，导致会话被服务端吊销（反复报 401）。没装 `codebuddy` 的话，装 WorkBuddy Code CLI：`npm install -g @tencent-ai/codebuddy-code`（或 `brew install Tencent-CodeBuddy/tap/codebuddy-code`）。
- 同一份目录可同时软链接到 `~/.workbuddy/skills/vibe-learning`、`~/.codex/skills/vibe-learning`、`~/.gemini/config/skills/vibe-learning`（以及 `~/.claude/skills/vibe-learning`），三端共用一个服务和数据目录。

## 出问题

- **点图标没反应、首页打不开**：运行 `node "$VL/serve.mjs"` 看它说什么；日志在 `~/.vibe-learning/server.log`。端口被占了，告诉他是哪个程序占的。
- **页面上说「找不到能用的 AI 命令行」**：先装好 `codebuddy` 并登录，或装好 `claude` 并登录，再重新打开学习页；`codebuddy` 换了位置可以设环境变量 `VIBE_LEARNING_CODEBUDDY`。
- **页面上说「还没有登录」**：用 `codebuddy` 时运行 `python3 "<技能目录>/login-workbuddy.py"` 完成专用凭据登录；用 `claude` 时运行 `claude` 登录。
- **页面上说「连不上 AI 服务」**：他上网要开代理的话，让他打开代理；代理写在 `~/.zshrc` 里的，图标每次打开会自己读到，改过代理要重新点一下图标（服务已经开着的，先运行 `node "$VL/serve.mjs" stop`）。
- **用量到上限**：等额度恢复再问。

## 卸载

先 `node "$VL/serve.mjs" stop`，再删掉「应用程序」里的 `Vibe Learning.app`、桌面上的「Vibe Learning」快捷方式和 `$VL` 这个文件夹。学习记录在 `~/.vibe-learning/`，要不要删问他。

## 改它

想改页面、回答的样子，或者换成别的 AI，在 `$VL` 里读 `AGENTS.md`。
