# Windows 上的 ChatGPT Work 本地执行器身份持久化

**v0.1.0-rc.1 私有审阅稿** · [English](README.md) · [完整调查与三张网络原理图](docs/investigation.md) · [实验记录](docs/validation.md) · [排障](docs/troubleshooting.md)

新建 Work 对话能读本机目录，退出桌面客户端再回到同一条对话，却只能看到 Linux。我们在一台 Windows 电脑上定位到了安装身份文件持久化失败。手动创建缺失的专用身份文件后，用户报告电脑重启后 3/3 条受测对话均可使用本机。原先受影响的旧对话仍未恢复。

> [!WARNING]
> 这是非官方临时方案。仅适用于与本案例一致的 Windows MSIX 布局。已有身份文件时，禁止删除、替换或复制他人的 UUID。脚本无自动撤销功能。请先审阅源码，包括 Common.ps1。仅有 Codex 5/5 重连、其他 EXDEV 或旧对话留在云端时，不应运行修复。

## 一、先区分两个故障

- **Codex 重连至 5/5**。本机在用户配置的 `[features]` 下启用 `respect_system_proxy = true` 后解决。已有配置段时不要重复声明。TUN 是社区替代方案，本机没有测试。见[网络排查](docs/investigation.md)。
- **Work 安装身份持久化失败**。需要专用文件缺失及同时匹配的日志证据。脚本只处理这一种情况。

## 二、先检查 LocalCache

本机的 `LocalCache` 是指向另一磁盘卷的目录联接（Junction）。这与 EXDEV 同时出现，但临时文件与正式文件位于同一父目录，现有证据不足以认定跨卷联接就是根因。**不要移除联接或搬迁缓存。**

先按[联接检查说明](docs/troubleshooting.md)核实布局。普通目录使用下方空参数表。跨盘联接默认被拦截，只有独立核对实际目标后，才可按排障页设置 `TrustedCacheTarget`。联接用户请跳过下方第一行，保留已核对的参数。

## 三、诊断与修复

解压后在受影响账户的普通 Windows 桌面终端进入仓库根目录，推荐 PowerShell 7。遵守设备执行策略。不要在沙盒、管理员终端或其他用户账户中修复。先保存工作并完全退出 ChatGPT 与 Codex，含托盘和后台进程。运行期间不要重启它们。

```powershell
$options = @{}
.\scripts\diagnose.ps1 @options
```

仅当 Identity 为 Missing、LogsRead 与 MatchingLines7d 均大于 0、ClientVisible 为 False，且错误时间对应实际故障时，再模拟运行。读不到日志、身份文件存在或无法确认路径时停止。

```powershell
.\scripts\repair.ps1 @options -WhatIf
```

确认模拟输出仅涉及当前用户的一个 Work 身份文件后，再单独运行以下命令，并在终端中确认。

```powershell
.\scripts\repair.ps1 @options -Confirm
```

脚本用排他创建方式写入一个新生成的 UUID v4 和换行。不会覆盖现有文件，不联网，不调用注册接口，不修改项目、代理、数据库或客户端代码。遇到异常请保留现场，部分写入也不要自行删除。详细返回值见[排障页](docs/troubleshooting.md)。

## 四、确认效果

```powershell
.\scripts\verify.ps1 @options
```

检查格式及日志后启动客户端。新建 Work 对话，只读检查系统和本地目录。完全退出并重开客户端，回到同一条对话重复检查，再复核日志。脚本无法验证服务端关联或写权限。请勿公开真实路径、标识、日志原文或对话内容。

[模拟测试及范围](docs/validation.md) · [技术调查](docs/investigation.md)

## 作者与致谢

作者 **LimGim** · AI 协作 **ChatGPT / Codex** · [MIT 许可证](LICENSE)

我们最初想重新连上旧对话，继续手头还没完成的工作。希望这些记录也能帮遇到同样问题的人少走些弯路。

- **三张原理图与 TUN 思路**　感谢 B 站 UP 主 **奔赴星光Asher** 的视频 [《GPT工作模式无法发送新会话 & Codex一直重连5/5，一个设置解决！！》](https://www.bilibili.com/video/BV1rbCEz7En7/)（BV1rbCEz7En7）。图一至图三均依据该视频重新绘制，依次说明系统代理与 TUN、五次重连与可能的 HTTPS 回退、HTTP CONNECT 与 WSS 隧道。原视频及画面不在本仓库授权范围内。
- **Codex 5/5 本机实测**　测试使用系统代理模式，未实测视频中的 TUN 方案。实际生效的改动是在用户配置中启用 `features.respect_system_proxy = true`。
- **Work 身份持久化**　LimGim 与 ChatGPT / Codex 共同排查了身份文件写入失败、EXDEV、临时身份回退和多会话重启表现。这部分独立调查与 V1.0 临时方案来自本机日志、代码观察及实验。
