# Changelog

本文件记录 Lito 的主要变更。格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，版本号遵循 [Semantic Versioning](https://semver.org/lang/zh-CN/)。

## [Unreleased]

### Added

- 设置页「清除浏览数据」：清除 Cookie、WebStorage、网页缓存与各标签历史，并立即落盘。
- 设置页「关于与开源许可」面板：版本、MIT 许可、字体 OFL、隐私摘要与仓库链接。
- 底栏、标签总览、标签扇与快捷入口的无障碍标签；清除输入与关闭标签 44vp 触控热区；标签扇小字号可读性调整。
- `model/Logger.ets` 统一封装 hilog 错误日志。
- 仓库协作基础：Vitest 纯函数单测、GitHub Actions CI、PR 标题检查、merge bot、Issue/PR 模板、隐私政策与发布指南。

### Changed

- 历史记录展示辅助函数抽到 `Models.ets`，由 `Index.ets` 与 `OmniboxPanel.ets` 共用。
- 标签扇按住进度更新节流；壁纸缩略图、历史匹配与图标路径缓存优化；存储写入防抖并支持 flush。

### Fixed

- `target=_blank` / `window.open` 新窗口链接处理、系统栏单一写入方、避让区动态更新。
- SSL 证书错误警示页（默认停止加载，可显式选择「继续访问（不推荐）」）、网页权限请求与定位默认拒绝、外部 scheme 白名单。
- `preferences` 数据校验与损坏回退、清除历史 / 关闭标签时的计时器与资源泄漏。
- 带端口主机名解析、emoji / 代理对首字符处理。

## [1.0.0] - 待发布

- 初始公开版本（HarmonyOS 7 / API 21）。正式发布时将上方 Unreleased 内容整理到对应版本并更新日期。
