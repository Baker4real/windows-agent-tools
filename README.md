---
type: readme
title: Windows Agent Tools
tags: [windows, gui, asar, screenshot, tooling]
intent: 说明 Windows 桌面 GUI 观察/原生输入适配层、截图几何辅助与 Electron ASAR 只读检索工具的入口与测试
---

# Windows Agent Tools

本仓库从 `D:\agents\projects\统一环境` 拆分独立（2026-12-30），收纳跨项目复用的 Windows 桌面 GUI 自动化适配层、截图几何校准工具与 Electron `app.asar` 只读检索工具。

## 工具清单

| 文件 | 用途 |
| --- | --- |
| [gui-session.mjs](gui-session.mjs) | 窗口观察令牌、观察失效门禁与 `@oai/sky` / Windows 原生会话适配 |
| [native-gui.mjs](native-gui.mjs) / [native-gui.py](native-gui.py) | Windows 原生窗口绑定截图、DPI/遮挡复核与安全鼠标点击传输 |
| [wechat-console-filter.mjs](wechat-console-filter.mjs) | 微信开发者工具 Console 预加载提示过滤事务与回滚验证 |
| [screenshot-geometry.mjs](screenshot-geometry.mjs) | 截图物理像素/逻辑坐标转换辅助（受管同步至 `D:\Codex\.codex\scripts\`） |
| [asar_extract.py](asar_extract.py) | Electron `.asar` 只读列表、正则检索、按路径提取与版本差分（由 `D:\Dev\tools\asar-extract\asar_extract.py` 转发） |
| [docs/gui-session.md](docs/gui-session.md) | 本机 GUI 适配层、微信 preload 过滤验收与 ASAR 只读检索合同 |

## 常用命令

```powershell
# 运行全部回归测试（Node、Python、PowerShell）
pwsh -NoProfile -File .\scripts\Run-Tests.ps1

# 检查或同步 D:\Codex\.codex\scripts\screenshot-geometry.* 与 D:\Dev\tools\asar-extract\ 转发入口
pwsh -NoProfile -File .\scripts\Deploy-WindowsAgentTools.ps1 -Mode Check
pwsh -NoProfile -File .\scripts\Deploy-WindowsAgentTools.ps1 -Mode Apply
```
