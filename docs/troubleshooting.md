# LocalCache 与运行结果 / LocalCache and results

## 先核对目录 / Inspect before opting in

本机 MSIX 包下的 LocalCache 是跨卷目录联接（Junction）。目录名看似在系统盘，实际数据位于另一卷。临时文件和正式文件位于同一父目录，单凭联接无法解释 EXDEV。不要删除联接、移动缓存或修改目录权限。

The observed LocalCache junction crosses volumes. This is an observation, not proof of causation. Do not remove the junction, relocate the cache or change ACLs.

在受影响账户的普通 PowerShell 中运行。检查只显示目录类型，不输出用户名、盘符或联接目标。失败时停止，勿分享终端标题、提示符或原始错误信息。

Run in the affected user's normal PowerShell session. Only the directory type is shown. Keep window titles, shell prompts and error details private.

```powershell
try {
    $cache = Join-Path $env:USERPROFILE 'AppData\Local\Packages\OpenAI.Codex_2p2nqsd0c76g0\LocalCache' -ErrorAction Stop
    $entry = Get-Item -LiteralPath $cache -Force -ErrorAction Stop
    if (!$entry.PSIsContainer) { 'Stop: unexpected entry' }
    elseif (!($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) { 'Ordinary directory' }
    elseif ($entry.LinkType -eq 'Junction') { 'Junction' }
    else { 'Stop: unsupported redirect' }
} catch { 'Stop: cannot inspect LocalCache' }
```

- 普通目录 / Ordinary directory — use `$options = @{}`.
- Junction — 仅在本机私下核对目标、所有者及写入权限。可在文件资源管理器中检查目录属性。无法独立确认目标时停止。不要在命令文本中粘贴路径，也不要自动信任查询结果。
- Junction — Independently verify the destination, ownership and permissions in private. Stop if unsure. The masked prompt below keeps the path out of command history. The script receives the path in memory. Never print or share the options variable.

```powershell
$privatePath = Read-Host 'Verified full path ending in LocalCache, no trailing slash' -AsSecureString
try {
    $options = @{ TrustedCacheTarget = [System.Net.NetworkCredential]::new('', $privatePath).Password }
} finally { $privatePath.Dispose() }
.\scripts\diagnose.ps1 @options
```

在同一终端沿用此变量。脚本核对联接的目标，不支持任意目录、符号链接、嵌套联接或网络共享。目标变化、无法核实或读取失败时停止。检查与写入之间仍存在时间差，排他创建防止覆盖同名文件，无法消除恶意目录替换风险。

Use the same variable in the same terminal. Other redirects and missing folders stop the checks. Exclusive creation protects an existing filename, but cannot prevent hostile directory swaps.

## 输出 / Output

| Output | 含义与操作 / Action |
|---|---|
| UUID / AlreadyPresent | 已有 UUID 形态的文件，保持原样。Leave it intact. Format alone does not prove registration. |
| Unexpected / UnexpectedEntry / EntryChanged | 文件异常或状态变化，停止。Stop and investigate. |
| NoEvidence | 未找到七天内符合条件的日志。Do not force a repair. |
| CloseClient / UnknownSession | 客户端仍在运行或终端无法确认会话。Exit the app and use a normal desktop terminal. |
| NoChange | 模拟运行或取消。Dry run or declined. |
| Created | 已创建。Restart and perform a same-conversation check. |
| Inconclusive / Stopped | 检查目录联接、日志、权限及客户端版本。Check layout and permissions. A failed write may leave a partial file. Never automatically delete it. |

退出码 / Exit codes: 0 = completed, including a skip or dry run. 2 = blocked or local verification failed. 3 = inconclusive or exception. A diagnostic exit of 0 does not authorize a repair.

MatchingLines7d 统计最近七天内 UTC 时间有效、同一行有专用名称、持久化警告及 EXDEV 的日志。MatchesSinceCreationInWindow 只计窗口内创建后发生的匹配行。日志缺失、格式更新、时钟变化或轮换都可能漏计。Logs may be incomplete. A zero count alone cannot establish success.
