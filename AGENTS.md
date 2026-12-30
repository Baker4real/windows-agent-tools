# Windows Agent Tools Agent 入口

本仓库维护跨项目复用的 Windows 桌面 GUI 自动化适配层、截图几何工具与 Electron ASAR 只读检索脚本。

## 关键约束

- 修改任一脚本后必须运行 `pwsh -NoProfile -File .\scripts\Run-Tests.ps1` 全部通过。
- `screenshot-geometry.*` 部署到 `D:\Codex\.codex\scripts\`，`asar_extract.py` 经 `D:\Dev\tools\asar-extract\` 转发；核验或更新使用 `scripts/Deploy-WindowsAgentTools.ps1`。
- 所有 GUI 原生输入工具仅在用户当前任务明确授权操控界面时调用，详见 [docs/gui-session.md](docs/gui-session.md)。
- 本仓库在 GitHub 上公开，提交前不得包含内网 IP、凭据或个人敏感信息；新克隆先运行 `git config core.hooksPath .githooks` 启用隐私与 UTF-8 无 BOM 提交前守卫。
