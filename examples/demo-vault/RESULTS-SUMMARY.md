# Demo 結果摘要

> **執行日期**：____________________
> **執行人**：____________________
> **標的合約**：VulnerableVault.sol（教學用，含 6 種預埋漏洞）

---

## 一、Demo 結論

執行本套 demo 後，可清楚展示三件事：

1. **工具能高效偵測程式碼層 pattern bug**——漏洞 #1-#5 被多個工具同時抓到
2. **工具完全無法偵測業務邏輯漏洞**——漏洞 #6 所有 SAST 工具均未抓到
3. **動態 invariant 測試是補強人工 audit 的關鍵**——漏洞 #6 透過 invariant test 被立即發現

---

## 二、工具偵測能力對照表

請以實際執行結果填寫（✓ 完整抓到 ｜ 🟡 部分提示 ｜ ❌ 未偵測 ｜ — 不適用）

| 漏洞 | 類別 | OWASP | Slither | Aderyn | Mythril | Solhint | forge lint | Invariant Test | 人工分析 |
|---|---|---|---|---|---|---|---|---|---|
| #1 Reentrancy | 程式碼 pattern | SC05 |   |   |   |   |   |   |   |
| #2 tx.origin | 認證 | SC01 |   |   |   |   |   |   |   |
| #3 Unchecked call | 程式碼 pattern | SC06 |   |   |   |   |   |   |   |
| #4 Weak randomness | 程式碼 pattern | SC09 |   |   |   |   |   |   |   |
| #5 Missing zero check | 輸入驗證 | SC04 |   |   |   |   |   |   |   |
| **#6 Business logic** | **業務邏輯** | **SC03** |   |   |   |   |   |   |   |

**合計**：

```
工具總偵測率（程式碼層）:  __ / __ 個漏洞 = __ %
工具總偵測率（業務邏輯）:  __ / 1  個漏洞 = __ %
人工分析偵測率:           __ / 6  個漏洞 = __ %
```

---

## 三、各工具執行時間

| 工具 | 執行時間 | 報告位置 |
|---|---|---|
| forge build | __ 秒 | `reports/01-forge-build.txt` |
| Slither | __ 秒 | `reports/02-slither-summary.txt` `reports/03-slither-full.txt` |
| Aderyn | __ 秒 | `reports/04-aderyn.md` |
| Mythril | __ 秒 | `reports/05-mythril.md` |
| Solhint | __ 秒 | `reports/06-solhint.txt` |
| Surya | __ 秒 | `reports/07-callgraph.svg` |
| forge invariant | __ 秒 | `reports/10-invariant-pass.txt` |
| forge trigger bug | __ 秒 | `reports/11-business-logic-bug.txt` |

---

## 四、關鍵截圖清單

| # | 檔名 | 內容 |
|---|---|---|
| 01 | tool_versions.png | 工具版本檢查（證明環境完整） |
| 02 | target_contract.png | 標的合約漏洞清單 |
| 03 | forge_build_lint.png | forge 內建 lint 警告 |
| 04 | slither_summary.png | Slither 嚴重度統計 |
| 05 | slither_findings.png | Slither 5 個 findings ★ |
| 06 | aderyn_report.png | Aderyn markdown 報告 |
| 07 | mythril_output.png | Mythril 結果（選擇性） |
| 08 | solhint.png | Solhint 風格警告 |
| 09 | callgraph.png | Surya 視覺化 |
| 10 | invariant_pass.png | invariant test PASS |
| 11 | business_logic_bug.png | 業務邏輯漏洞被抓到 ★⭐ |
| 12 | summary_table.png | 最終對照表 ★⭐ |

★ = 簡報必用｜⭐ = 整份 demo 最關鍵的兩張

---

## 五、給觀眾的結論

整份 demo 證明的核心觀點：

```
✓ 自動化工具是審計流程不可或缺的起點
  — 能高效抓到 80% 程式碼層 pattern bug
  — 大幅加速人工審計的準備階段

✗ 自動化工具有明確的能力邊界
  — 業務邏輯漏洞完全無法偵測
  — 經濟模型錯誤完全無法偵測
  — 跨合約 composability 風險完全無法偵測

= 完整 audit 必須結合三個層次
  ① 工具廣度初篩（30% 工時）
  ② 人工深度審查（60% 工時）
  ③ 動態 invariant 驗證（10% 工時）
```

---

## 六、給企業的建議（用於最後一張 PPT）

1. **善用工具做開發階段自掃**——可降低後續 audit 報價 10-20%
2. **不要僅依賴自動化工具報告**——即使工具回報「無 High/Critical」也不代表合約安全
3. **要求審計團隊提供人工分析比例**——業界標準應達 70% 以上人工工時
4. **要求審計輸出包含可執行 PoC**——這是人工分析品質的明確證明
5. **建立 CI/CD 整合的工具自動化**——把工具當成「日常防線」，而非一次性檢測

---

*本摘要為截圖完成後填寫，作為簡報附錄與內部 wiki 參考資料*
