# 智能合約資安檢測工具 Demo 執行指南

# \---

## 〇、Demo 環境準備

### 0.1 建立專案目錄

```bash
mkdir -p \\\\\\\~/audit-toolkit/examples/demo-vault
cd \\\\\\\~/audit-toolkit/examples/demo-vault

# 初始化 Foundry 專案
forge init . --no-git

# 移除 Foundry 預設範例
rm -f src/Counter.sol test/Counter.t.sol script/Counter.s.sol

# 建立報告目錄
mkdir -p reports/screenshots
```

### 0.2 放入 demo 檔案

把本套件提供的兩個檔案放進對應位置：

```
demo-vault/
├── src/
│   └── VulnerableVault.sol         ← 故意有 6 個漏洞的合約
├── test/
│   └── VulnerableVault.t.sol       ← Invariant 測試
└── foundry.toml                     (forge init 自動生成)
```

\---

## 一、Step 0：工具版本檢查（截圖 1）

**目的**：證明工具完整就緒。

**指令**：

```bash
echo "===== Smart Contract Audit Toolkit ====="
echo ""
echo " Static Analysis (SAST)"
slither --version 2>\\\\\\\&1 | head -1
myth version | grep -v Warning
aderyn --version
solhint --version
echo ""
echo " Development Framework"
forge --version
solc --version
echo ""
echo " Fuzzing \\\\\\\& Formal Verification"
echidna --version 2>\\\\\\\&1 | head -1
medusa --version
halmos --version
echo ""
echo " Visualization"
surya --version
sol2uml --version
```

**預期輸出範例**：

```
===== Smart Contract Audit Toolkit =====

📦 Static Analysis (SAST)
0.11.5
Mythril version v0.24.8
aderyn 0.x.x
6.0.x

🔧 Development Framework
forge Version: 1.x.x
solc, the solidity compiler commandline interface
Version: 0.8.x

🎯 Fuzzing \\\\\\\& Formal Verification
Echidna 2.x.x
medusa 0.x.x
halmos 0.3.x

📊 Visualization
0.4.x
2.x.x
```

**截圖建議**：完整截圖 terminal，展示所有工具版本。

\---

## 二、Step 1：看標的合約（截圖 2）

**目的**：展示要測試的合約內容。

**指令**：

```bash
cat src/VulnerableVault.sol
```

**重點觀察**：合約有 6 種漏洞，每種都有註解標示。**截圖時可以截開頭的漏洞清單註解**，這是最有衝擊力的畫面。

**截圖建議**：截合約檔案開頭的「漏洞清單」註解區塊（第 6-15 行）。

\---

## 三、Step 2：forge build 內建 lint（截圖 3）

**目的**：展示 Foundry 內建的輕量級 SAST。

**指令**：

```bash
forge build 2>\\\\\\\&1 | tee reports/01-forge-build.txt
```

**預期看到**：

```
warning\\\\\\\[erc20-unchecked-transfer]: ...   ← 漏洞 #3
warning\\\\\\\[block-timestamp]: ...            ← (合約內無此 pattern,可能不出現)
```

**截圖建議**：截 warning 訊息與「Compiler run successful!」並存的畫面，凸顯**編譯成功但有警告**。

\---

## 四、Step 3：Slither 主力 SAST（截圖 4-5）

**目的**：展示業界最強 SAST 工具的偵測能力。

### 4.1 Slither 摘要報告

**指令**：

```bash
slither . --print human-summary 2>\\\\\\\&1 | tee reports/02-slither-summary.txt
```

**預期輸出**：

```
Compiled with solc
Number of contracts (excluding tests) : 1
Source lines of code (SLOC) : \\\\\\\~80

Number of optimization issues: 2
Number of informational issues: 4
Number of low issues: 3
Number of medium issues: 1
Number of high issues: 2
```

**截圖建議**：截嚴重度統計表。

### 4.2 Slither 完整 detector 輸出

**指令**：

```bash
slither . 2>\\\\\\\&1 | tee reports/03-slither-full.txt
```

**預期偵測到**：

```
✅ INFO:Detectors:
Reentrancy in VulnerableVault.withdraw() (...)    ← 漏洞 #1
External calls:
    - (sent) = msg.sender.call{value: bal}("")
State variables written after the call(s):
    - balances\\\\\\\[msg.sender] = 0
Reference: ...#reentrancy-vulnerabilities

✅ INFO:Detectors:
VulnerableVault.adminWithdraw uses tx.origin     ← 漏洞 #2
for authorization
Reference: ...#dangerous-usage-of-txorigin

✅ INFO:Detectors:
Low level call ignores return value             ← 漏洞 #3
in VulnerableVault.sendBonus(address,uint256)
Reference: ...#unchecked-low-level-calls

✅ INFO:Detectors:
VulnerableVault.lottery() uses a weak PRNG      ← 漏洞 #4
Reference: ...#weak-PRNG

✅ INFO:Detectors:
VulnerableVault.transferOwnership() lacks       ← 漏洞 #5
a zero-check on owner
Reference: ...#missing-zero-address-validation

❌ (漏洞 #6 emergencyReset 完全沒被提及)
```

**截圖建議**：截 5 個 finding 並列的長截圖。

\---

## 五、Step 4：Aderyn 互補 SAST（截圖 6）

**目的**：展示另一個 Rust-based SAST 工具，輸出格式不同但偵測能力類似。

**指令**：

```bash
aderyn . --output reports/04-aderyn.md
cat reports/04-aderyn.md | head -50
```

**預期看到**：類似 Slither 的結果，但 markdown 格式更漂亮。

**截圖建議**：截 aderyn report 的開頭 summary 表 + 第一個 high finding。

\---

## 六、Step 5：Mythril 符號執行（截圖 7）

**目的**：展示符號執行工具，理論上能找到更深層的問題。

**指令**：

```bash
myth analyze src/VulnerableVault.sol --solv 0.8.24 -o markdown \\\\\\\\
    > reports/05-mythril.md 2>\\\\\\\&1
cat reports/05-mythril.md
```

**注意**：Mythril 需要連 `solc-bin.ethereum.org` 下載 solc。如果你網路被擋：

```bash
# 改用本機 solc
export SOLC\\\\\\\_PATH=$(which solc)
myth analyze src/VulnerableVault.sol --solv $(solc --version | grep -oP '\\\\\\\\d+\\\\\\\\.\\\\\\\\d+\\\\\\\\.\\\\\\\\d+' | head -1) \\\\\\\\
    -o markdown > reports/05-mythril.md 2>\\\\\\\&1
```

**預期偵測到**：

```
==== State access after external call ====
SWC ID: 107                                     ← 漏洞 #1 Reentrancy
Severity: Medium

==== External Call To User-Supplied Address ====
SWC ID: 107                                     ← 漏洞 #3 unchecked call
Severity: Low

❌ (漏洞 #6 emergencyReset 完全沒被提及)
```

**截圖建議**：截 SWC ID 與 severity 並列的畫面。

**如果 Mythril 跑不起來**：跳過，在最終對照表標註「Mythril: 環境限制未跑」。

\---

## 七、Step 6：Solhint 風格 Linter（截圖 8）

**目的**：展示風格層的檢查工具。

**指令**：

```bash
solhint 'src/\\\\\\\*\\\\\\\*/\\\\\\\*.sol' 2>\\\\\\\&1 | tee reports/06-solhint.txt
```

**預期看到**：

```
src/VulnerableVault.sol
  XX:X  error    Avoid to use tx.origin              avoid-tx-origin
  XX:X  warning  Avoid to use low level calls        avoid-low-level-calls
```

**截圖建議**：截看得到 `avoid-tx-origin` 規則的畫面。

\---

## 八、Step 7：Surya 視覺化（截圖 9）

**目的**：展示工具不只能找漏洞，還能視覺化合約結構，**為人工 audit 鋪路**。

**指令**：

```bash
# 函式呼叫圖
surya graph src/VulnerableVault.sol > reports/graph.dot
dot -Tsvg reports/graph.dot > reports/07-callgraph.svg

# 繼承關係
surya inheritance src/VulnerableVault.sol > reports/08-inheritance.dot
dot -Tsvg reports/08-inheritance.dot > reports/08-inheritance.svg

# 函式清單(attack surface)
surya describe src/VulnerableVault.sol 2>\\\\\\\&1 | tee reports/09-functions.txt
```

**截圖建議**：用瀏覽器開 `callgraph.svg`，截那張漂亮的視覺化圖。這張圖對非技術主管特別有說服力。

\---

## 九、Step 8：Foundry 動態測試（截圖 10-11）

**目的**：證明**靜態工具沒抓到的漏洞 #6，動態 invariant test 抓得到**——這是整份 demo 最關鍵的訊息。

### 9.1 跑 invariant test（正常情況）

**指令**：

```bash
forge test --match-contract VulnerableVaultInvariantTest -vvv 2>\\\\\\\&1 | \\\\\\\\
    tee reports/10-invariant-pass.txt
```

**預期看到**：

```
Ran 2 tests for test/VulnerableVault.t.sol:VulnerableVaultInvariantTest
\\\\\\\[PASS] invariant\\\\\\\_eth\\\\\\\_balance() (runs: 256, calls: 128000, reverts: ...)
\\\\\\\[PASS] invariant\\\\\\\_solvency() (runs: 256, calls: 128000, reverts: ...)

Suite result: ok. 2 passed; 0 failed
```

**截圖建議**：截兩個 PASS + runs: 256 的畫面。

### 9.2 觸發業務邏輯漏洞（漏洞 #6 ⭐）

**指令**：

```bash
forge test --match-contract TriggerBusinessLogicBug -vvv 2>\\\\\\\&1 | \\\\\\\\
    tee reports/11-business-logic-bug.txt
```

**預期看到**：

```
\\\\\\\[PASS] test\\\\\\\_emergencyResetBreaksInvariant()
   Traces:
     ├─ vault.deposit{value: 5 ether}()
     ├─ vault.emergencyReset()
     ├─ address(vault).balance = 5 ether     ← 還有 5 ETH
     ├─ vault.totalSupply()   = 0            ← 但 totalSupply 變 0
     └─ Invariant 被破壞!
```

**關鍵訊息**：**此漏洞 Slither/Aderyn/Mythril 全部沒抓到，但只要動態執行 invariant 檢查就能看到狀態不一致**。

**截圖建議**：截 trace 區段，凸顯 `balance = 5 ether` vs `totalSupply = 0` 的對比。

\---

## 十、Step 9：對照表整理（截圖 12）

**目的**：用一張表總結所有工具的偵測能力。

### 10.1 建立對照表

把所有結果整理到 `reports/SUMMARY.md`（已在套件中提供模板）：

```bash
nano reports/SUMMARY.md
```

填入每個工具的實際偵測結果。

**預期表格**：

|漏洞|類別|Slither|Aderyn|Mythril|Solhint|forge|Invariant|人工|
|-|-|-|-|-|-|-|-|-|
|#1 Reentrancy|SC05|✓|✓|✓|✓|—|🟡|✓|
|#2 tx.origin|SC01|✓|✓|—|✓|—|—|✓|
|#3 Unchecked call|SC06|✓|✓|🟡|✓|—|—|✓|
|#4 Weak randomness|SC09|✓|✓|—|—|—|—|✓|
|#5 Missing zero check|SC04|✓|✓|—|—|—|—|✓|
|**#6 Business logic**|**SC03**|**❌**|**❌**|**❌**|**❌**|**❌**|**✓**|**✓**|

### 10.2 視覺化呈現

**截圖建議**：把這個表格放在 PPT 最後一頁，**凸顯漏洞 #6 那整行**——這是「**工具能做到什麼、不能做到什麼**」的最直接證據。

\---

## 十一、截圖整理檢查清單

跑完所有步驟後，你應該有 12-15 張截圖：

```
☐ 01\\\\\\\_tool\\\\\\\_versions.png         工具版本檢查
☐ 02\\\\\\\_target\\\\\\\_contract.png       標的合約漏洞清單註解
☐ 03\\\\\\\_forge\\\\\\\_build\\\\\\\_lint.png      forge build 內建 lint
☐ 04\\\\\\\_slither\\\\\\\_summary.png       Slither 嚴重度統計
☐ 05\\\\\\\_slither\\\\\\\_findings.png      Slither 5 個 findings
☐ 06\\\\\\\_aderyn\\\\\\\_report.png         Aderyn markdown 報告
☐ 07\\\\\\\_mythril\\\\\\\_output.png        Mythril 符號執行結果 (選擇性)
☐ 08\\\\\\\_solhint.png               Solhint 風格警告
☐ 09\\\\\\\_callgraph.png             Surya 視覺化
☐ 10\\\\\\\_invariant\\\\\\\_pass.png        invariant test PASS
☐ 11\\\\\\\_business\\\\\\\_logic\\\\\\\_bug.png    業務邏輯漏洞被 invariant 抓到 ⭐
☐ 12\\\\\\\_summary\\\\\\\_table.png         最終對照表
```

\---

## 十二、最終訊息（給觀眾）

整份 demo 想傳達的三個核心訊息：

```
1. 工具能高效偵測程式碼層 pattern bug (漏洞 #1-#5)
   → 截圖 #5 是證據

2. 工具完全無法偵測業務邏輯漏洞 (漏洞 #6)
   → 截圖 #11 + #12 是證據

3. 完整 audit 必須結合工具 + 人工 + 動態測試
   → 截圖 #11 證明 invariant test 是關鍵橋樑
```

**簡報結尾建議的一句話**：

> 「工具能告訴你『程式碼寫得對不對』，
>  但只有資深審計人員能告訴你『業務邏輯設計得對不對』。」

\---

## 附錄：故障排除

|問題|解法|
|-|-|
|Mythril 卡住下載 solc|跳過此步驟，在對照表標註「未跑」|
|Slither 報 0.8.x not found|`solc-select install 0.8.24 \\\\\\\&\\\\\\\& solc-select use 0.8.24`|
|forge build 失敗|`forge clean \\\\\\\&\\\\\\\& forge build`|
|invariant test 全部 PASS（沒看到 FAIL）|跑 `TriggerBusinessLogicBug` 而不是 `VulnerableVaultInvariantTest`|
|Surya callgraph.svg 無法開|安裝 graphviz: `sudo apt install graphviz`|

\---

*本指南為智能合約資安檢測方法論文件之配套 demo 執行指南*

