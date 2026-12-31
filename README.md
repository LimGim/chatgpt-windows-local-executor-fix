# Windows Work executor persistence • v0.1.0-rc.1 • Private review

[中文说明](README.zh-CN.md) · [Investigation](docs/investigation.md) · [Validation](docs/validation.md) · [Troubleshooting](docs/troubleshooting.md)

After restarting ChatGPT desktop, an existing Work conversation ran in Linux while a new one could still read the Windows computer. On one Windows 10.0.26300 machine running OpenAI.Codex MSIX 26.1218.14179.0, the desktop log repeatedly showed EXDEV when persisting the Work executor installation ID. Pre-creating the missing identity helped newly created conversations retain local access. The tester reported 3/3 successful checks after a Windows reboot. An affected older conversation still ran in Linux.

> [!WARNING]
> Unofficial, single-machine workaround. Do not use this to fix Codex 5/5 retries, generic EXDEV errors or a cloud-only conversation. Never share, replace or copy an installation identity. No automatic undo. Do not proceed if the layout, owner or failure is unclear.

## Before running

Use a normal Windows desktop terminal in the affected account. PowerShell 7 is recommended. Review all scripts including Common.ps1. Follow local execution policy. Close ChatGPT and Codex fully before repair, including tray and background processes. Do not restart them until the command completes. Do not run elevated or in a sandbox. Process checks are best effort.

**LocalCache junction.** On the test PC, LocalCache was a directory junction to a different volume. This may matter, but both the temporary and final names share a parent. The junction alone does not establish the cause of EXDEV. By default a redirected path stops the scripts. Follow [the target check](docs/troubleshooting.md) before proceeding. Do not move the cache or remove the junction.

## Run from the extracted repository root

```powershell
$options = @{}  # For a junction, use the reviewed options in troubleshooting instead.
.\scripts\diagnose.ps1 @options
```

Proceed only for Missing with matching, recent, file-specific errors on this installation. Check the timestamps against the failure. Logs are read locally. Only metadata is printed. If the diagnosis is inconclusive, stop.

```powershell
.\scripts\repair.ps1 @options -WhatIf
.\scripts\repair.ps1 @options -Confirm
.\scripts\verify.ps1 @options
```

The repair creates only the absent Work identity using exclusive creation and a locally generated UUID v4. No network calls, app edits, database edits, registration calls or log uploads. If interrupted, leave any existing entry intact. Read the result codes before proceeding.

Restart the client. Create a new Work conversation, check an existing local directory without writing, exit the app completely, then reopen the same conversation and repeat. Verify again after startup. The local script cannot prove server association, process continuity or write access.

## Separate symptom: Codex 5/5

On this device, adding `respect_system_proxy = true` under the existing `[features]` section of the user config resolved visible retries. Do not duplicate keys. [Official proxy scope](https://learn.chatgpt.com/docs/enterprise/managed-configuration) · [WSS requirements](https://help.openai.com/en/articles/9247338-network-recommendations-for-chatgpt-errors-on-web-and-apps). TUN was not tested here. The Chinese investigation includes three original network diagrams.

Run isolated tests with `pwsh -NoProfile -File .\tests\Smoke.ps1`. See validation for limitations.

## Acknowledgements

**Author** LimGim · **AI assistance** ChatGPT / Codex · [MIT License](LICENSE)

We started this project to reconnect older conversations and continue unfinished work. We hope these findings help others diagnose similar failures.

All three diagrams in the [investigation](docs/investigation.md) were redrawn from [奔赴星光Asher’s Bilibili video on Work and Codex retries](https://www.bilibili.com/video/BV1rbCEz7En7/) (BV1rbCEz7En7). The video explains TUN routing, five retries with possible HTTPS fallback, and WSS over HTTP CONNECT. The original video and frames are excluded from this project's license.

The test used the system proxy mode. TUN was not tested. Enabling the native runtime’s system proxy setting resolved the visible retries on this machine. LimGim and ChatGPT / Codex independently investigated the Work identity file, EXDEV errors and restart behavior through local logs, code inspection and tests.
