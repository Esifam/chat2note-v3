# Codex Project Notes

## Encoding

This Flutter project contains Chinese text and emoji in Dart, Kotlin, JSON, and Markdown files. Treat all project files as UTF-8.

When using PowerShell to inspect files, prefer explicit UTF-8 commands:

```powershell
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Get-Content path\to\file.dart -Encoding UTF8
Set-Content path\to\file.dart -Encoding UTF8
```

Do not replace Chinese text or emoji with mojibake, pinyin, ASCII placeholders, or English labels unless the user asks for that UI change. If terminal output shows mojibake, re-read the file with `-Encoding UTF8` before editing.

Prefer `apply_patch` for code edits so existing UTF-8 text is preserved.
