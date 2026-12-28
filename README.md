# Vibe Learning（WorkBuddy 版）

想学什么，写一句话。AI 回答你的时候，会一边讲一边把背后的道理画成一张图：有哪几样东西、它们怎么连、背后是哪条规律。看懂了图，你就能自己往下推。

它在你的 Mac 上运行，是一个 WorkBuddy skill，也是一个本机网页应用。回答问题优先用 WorkBuddy Code CLI（`codebuddy`），没装时用 Claude Code（`claude`）。

![首页：写一句想学的](docs/images/home.png)

![一步记录的图：每页出一个变化，讲它的话就画在旁边](docs/images/step.png)

![翻到最后，整张图连起来](docs/images/answer.png)

## 能做什么

- **每个回答一张 AI 自己画的图**。图上写真名字（术语），每个跟一句大白话。讲的是有先后的事，图会一页一页翻：每页出一个变化，讲它的那句话就画在旁边，像老师在白板上边讲边画。
- **哪段没看懂，选中它接着问**。问答挂在旁边的备注里，备注还能展开成一整页，里面再选中再问。
- **记着你一路是怎么问下来的**。左边的目录、顶上的地图，重点的页可以标颜色。
- **复述**：想看看自己是不是真懂了，用自己的话讲一遍。AI 把你讲的画出来，和正确的对比，改掉想错的地方。改好的图可以收进首页的「思维模型」。
- **都在你自己的电脑上**：学习记录存在本机，提问用的是你自己的 AI 命令行登录的账号和额度。

## 安装

需要一台 Mac，再准备下面任意一个能回答的 AI 命令行：

- **WorkBuddy Code CLI（推荐，页面会用 WorkBuddy 的 `codebuddy` 回答）**：`npm install -g @tencent-ai/codebuddy-code`（或用 Homebrew：`brew install Tencent-CodeBuddy/tap/codebuddy-code`），然后用专用脚本登录：`python3 ~/.workbuddy/skills/vibe-learning/login-workbuddy.py`（仓库目录下直接跑 `python3 login-workbuddy.py` 也可以），在弹出的浏览器页面点授权即可。凭据单独存在 `~/.vibe-learning/codebuddy-auth.info`，不跟桌面版 WorkBuddy 或其它终端里的 `codebuddy` 抢同一份令牌；Vibe Learning 内部也会串行执行 `codebuddy`，避免并发刷新令牌触发服务端封号。如果你已经用普通 `codebuddy` 登录过、还没生成专用凭据，页面也会先回退使用默认凭据。
- **Claude Code（没有 `codebuddy` 时自动回退）**：装好并登录 [Claude Code](https://claude.com/claude-code)。

然后在 Vibe Learning 仓库文件夹里运行：

```
bash install.sh
```

一两分钟就装好。装好后浏览器会自己打开首页，桌面上多一个「Vibe Learning」图标，它同时被装成 WorkBuddy skill（`~/.workbuddy/skills/vibe-learning/`），以后在 WorkBuddy 里打 `/vibe-learning` 就能用。

### 让 WorkBuddy 帮你装

把这个仓库放到本机（或给 WorkBuddy 它的仓库地址），在 WorkBuddy 里说：

```
帮我安装 Vibe Learning：<这个仓库的路径或地址>
```

它会照着 `SKILL.md` 和 `install.sh` 做完，并告诉你怎么用。

### 给 AI 看：帮用户安装时照这个做

1. 在仓库文件夹里运行 `bash install.sh`。它会把程序复制到 `~/.workbuddy/skills/vibe-learning/`，没有 18 版以上的 Node 就下载一份只给它用的（放在 `~/.vibe-learning/_node/`），再在「应用程序」里做图标、桌面放快捷方式、打开首页。不需要管理员密码。
2. 中途出错，照报错的话处理。多半是网络：上 GitHub 或 nodejs.org 要开代理的，请用户打开代理再运行一次。
3. 跑完，把最后「装好了」那一段原样转告用户，并提醒他：想用 WorkBuddy 回答，要装好并登录 WorkBuddy Code CLI（`codebuddy`）。

## 怎么用

- **打开**：点桌面上的「Vibe Learning」（「应用程序」里也有，可以拖到程序坞），或者在 WorkBuddy 里打 `/vibe-learning`。
- **学**：在首页写一句想学的东西，按回车。有先后的事，图会分几页，点「下一步」往下翻。
- **追问**：哪一段没看懂，用鼠标选中它，点「问 WorkBuddy」。
- **复述**：鼠标移到回答上，点右上角的复述图标，用自己的话讲一遍。

## 要知道的

- **花的是你 AI 命令行账号的额度**。每个回答都认真想，一个回答一般要一两分钟，比平时聊天花得多。
- **用哪个 AI**：默认有 `codebuddy`（WorkBuddy Code CLI）就用它，没有就用 `claude`（Claude Code）。想固定其中一个，在 `~/.vibe-learning/settings.json` 里写 `{"agent": "workbuddy"}` 或 `{"agent": "claude"}`，下一次提问起生效。
- **学习记录**存在 `~/.vibe-learning/`，只在你的电脑上。
- **AI 能碰什么**：能上网查资料；不能运行命令。WorkBuddy / Codex / Claude 后端只读得到每个学习项目自己的文件夹、只能往项目的 `files/` 里写；**Antigravity（`agy`）后端例外**：因 `agy` 命令行 `--settings` 中 `deny` 永远覆盖 `allow`、且未命中 `deny` 的读写会被放行，`agy` 目前采用「禁止终端命令、禁止改写 `topic.json`/`data/`/`media/`/`source/` 与项目内非 `files/` 项、禁止读写 `~/.vibe-learning` 其他兄弟项目及 `~/.ssh` / `~/.gemini` 等敏感目录和 shell 启动文件 + 提示词约束」，**并非对任意项目外路径的硬隔离**。想让它讲你电脑上的代码、软件，在对话里说「让 Vibe Learning 能读我电脑上的文件」（会先跟你说清楚风险）。
- 目前只支持 Mac，页面和回答都是中文。

## 更新和卸载

- **更新**：在 WorkBuddy 里说「更新 Vibe Learning」（会从装的时候记下的仓库文件夹重新复制），或者到仓库文件夹再运行一次 `bash install.sh`。学习记录不动。
- **卸载**：在 WorkBuddy 里说「卸载 Vibe Learning」。

## 换成别的 AI

整个程序只有一处在调用 AI：`serve.mjs` 里的 `startAgent()`。现在内置 4 个命令行后端，默认按顺序自动检测：

- **WorkBuddy**：`codebuddy -p`（保留串行优先队列和独立凭据）
- **Codex**：`codex app-server`（JSON-RPC 流式）
- **Antigravity**：`agy`（`stream-json` 流式）
- **Claude Code**：`claude -p`

在 `~/.vibe-learning/settings.json` 里写 `{"backend": "codex"}`（可选 `workbuddy` / `codex` / `agy` / `claude`，兼容旧字段 `agent`）即可切换，下一次提问起生效；也支持环境变量 `VIBE_LEARNING_BACKEND`。同一份目录可以软链接到 `~/.workbuddy/skills/vibe-learning`、`~/.codex/skills/vibe-learning`、`~/.gemini/config/skills/vibe-learning` 共用。

## 它是怎么运转的

```
浏览器里的页面  ⇄  serve.mjs（本机的小服务，127.0.0.1:4178）  ⇄  codebuddy -p（WorkBuddy Code CLI）
                         │                                      或 claude -p（Claude Code）
                  ~/.vibe-learning/<项目>/：问答、资料
```

页面把问题和这一页的来龙去脉发给本机的小服务，小服务调用你电脑上的 AI 命令行，回答边写边传回页面，页面边收边画。回答的格式和画图的规矩在 `answer-spec.md`，设计为什么是现在这样在 `docs/design.md`，改它之前先读 `AGENTS.md`。

## 协议

[MIT](LICENSE)。页面用到的开源库（marked、DOMPurify、KaTeX）和它们的协议见 [`vendor/`](vendor/README.md)。本项目改编自 [Tasihi89/vibe-learning](https://github.com/Tasihi89/vibe-learning)。
