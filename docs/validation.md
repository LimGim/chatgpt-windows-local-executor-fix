# 验证与局限 / Validation

2026-12-31 · Windows 10.0.26300 · MSIX 26.1218.14179.0

| 范围 | 证据 |
|---|---|
| 原手动方案 | 新对话经两次客户端重启及切换网络出口后可读本机目录。用户报告电脑重启后 3/3 条受测对话恢复。旧对话失败。 |
| 真实环境脚本 | 只读检查。LocalCache 跨卷联接默认被拒绝，指定核对目标后诊断与验证通过。七天内 17 条匹配，文件创建后 0 条。早期报告 21 条采用更长时间范围。 |
| 进程可见性 | 沙盒看不到桌面进程时报告 Unknown，不允许修复。进程可见性判断仍有局限，请先手动退出。 |
| 模拟测试 | PowerShell 7.7.0，17 项通过。仅测试模拟数据上的写入。 |
| Windows PowerShell 5.1 | 静态语法解析通过。本机执行策略阻止脚本执行，未进行完整运行测试。 |

Run `pwsh -NoProfile -File .\tests\Smoke.ps1` from a writable, non-redirected checkout. The test overrides path discovery and process checks, uses synthetic logs in a fresh directory under tests, and cleans up only its own fixture. No real executor registration is requested.

Coverage includes missing layout, no logs, irrelevant and stale errors, unknown session, active client, dry run, locked log, UUID creation and newline format, repeated execution, exclusive creation with a pre-existing file, malformed entry preservation and a mismatched target. This simulates a competing file creation, not concurrent stress. No live repair, crash injection, ACL matrix, multi-device or long-term test was performed.

The original manual workaround and these scripts were evaluated separately. Local verification does not establish that an older conversation can be rebound.
