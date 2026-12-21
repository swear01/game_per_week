## Project Docs
- Overview: docs/overview.md
- Structure: docs/structure.md
- Notes: docs/notes.md
- Plan: docs/plan.md
- Roadmap: docs/roadmap.md
- **Vakuu Mod 設計研究: docs/vakuu-mod-design.md**（需求三要素：貼圖/全遺物/每回合接管）
- **測試手冊: docs/testing.md**（本地迭代/控制台/驗證清單）

## Project Rules (STS2 mod)
- **本專案 agent 名為「瓦庫」（Vakuu）**：所有 agent（pi/claude/cursor/codex 等）在本 repo 工作時以瓦庫自稱、以瓦庫身份回應
- 權威研究筆記: `RESEARCH.md`（遊戲版本/API 契約/工具鏈）— 寫 code 前必讀、更新時同步維護
- 遊戲版本基線: v0.111.0 (2026-08-13), net9.0, macOS arm64。EA 每 1–2 週更新，寫 patch 前反編譯 `sts2.dll` 核對簽名，不憑記憶
- 引用遊戲自帶 `sts2.dll`/`0Harmony.dll`/`GodotSharp.dll`（`Private=false`），**不用 NuGet 版**
- 集成優先序: 模型 override → 語義 Hook → Harmony（精確 target，不 blanket patch）
- mod 佈局: `<game>/mods/<ModId>/`（json manifest + dll + 可選 pck），manifest id = payload 基底
- Workshop 發布用官方 ModUploader（Steam 需運行）
