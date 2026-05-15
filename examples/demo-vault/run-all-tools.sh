#!/bin/bash
# run-all-tools.sh
# 一鍵跑完所有工具,結果存入 reports/
# 使用方式: bash run-all-tools.sh

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

mkdir -p reports

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Smart Contract Audit Demo - All Tools     ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
echo ""

# ───────────────────────────────────────────
# Step 0: 工具版本
# ───────────────────────────────────────────
echo -e "${GREEN}[Step 0] Tool versions${NC}"
{
    echo "===== Smart Contract Audit Toolkit ====="
    echo ""
    echo "📦 SAST"
    slither --version 2>&1 | head -1
    myth version 2>&1 | grep -v "Warning\|^$" | head -1
    aderyn --version 2>&1 | head -1
    solhint --version
    echo ""
    echo "🔧 Framework"
    forge --version | head -1
    solc --version | tail -1
    echo ""
    echo "🎯 Fuzzing & FV"
    medusa --version
    halmos --version
    echo ""
    echo "📊 Visualization"
    surya --version
} | tee reports/00-tool-versions.txt
echo ""

# ───────────────────────────────────────────
# Step 1: forge build (含內建 lint)
# ───────────────────────────────────────────
echo -e "${GREEN}[Step 1] forge build (with built-in lint)${NC}"
forge build 2>&1 | tee reports/01-forge-build.txt
echo ""

# ───────────────────────────────────────────
# Step 2: Slither
# ───────────────────────────────────────────
echo -e "${GREEN}[Step 2] Slither${NC}"
echo -e "${YELLOW}  ├─ Summary${NC}"
slither . --print human-summary 2>&1 | tee reports/02-slither-summary.txt
echo ""
echo -e "${YELLOW}  └─ Full detectors${NC}"
slither . 2>&1 | tee reports/03-slither-full.txt
echo ""

# ───────────────────────────────────────────
# Step 3: Aderyn
# ───────────────────────────────────────────
echo -e "${GREEN}[Step 3] Aderyn${NC}"
aderyn . --output reports/04-aderyn.md 2>&1 || echo "Aderyn finished"
echo "Report saved to reports/04-aderyn.md"
head -50 reports/04-aderyn.md
echo ""

# ───────────────────────────────────────────
# Step 4: Mythril (可能因 DNS 失敗)
# ───────────────────────────────────────────
echo -e "${GREEN}[Step 4] Mythril (符號執行)${NC}"
SOLC_VERSION=$(solc --version 2>/dev/null | grep -oP '\d+\.\d+\.\d+' | head -1)
if myth analyze src/VulnerableVault.sol --solv "${SOLC_VERSION:-0.8.24}" -o markdown \
    > reports/05-mythril.md 2>&1; then
    echo "Mythril complete"
    head -30 reports/05-mythril.md
else
    echo -e "${RED}  Mythril 失敗 (可能因 solc 下載問題,跳過)${NC}"
    echo "Mythril skipped due to environment issue" > reports/05-mythril.md
fi
echo ""

# ───────────────────────────────────────────
# Step 5: Solhint
# ───────────────────────────────────────────
echo -e "${GREEN}[Step 5] Solhint${NC}"
solhint 'src/**/*.sol' 2>&1 | tee reports/06-solhint.txt || true
echo ""

# ───────────────────────────────────────────
# Step 6: Surya 視覺化
# ───────────────────────────────────────────
echo -e "${GREEN}[Step 6] Surya 視覺化${NC}"
if command -v dot &> /dev/null; then
    surya graph src/VulnerableVault.sol | dot -Tsvg > reports/07-callgraph.svg 2>&1
    surya inheritance src/VulnerableVault.sol | dot -Tsvg > reports/08-inheritance.svg 2>&1
    echo "Callgraph: reports/07-callgraph.svg"
    echo "Inheritance: reports/08-inheritance.svg"
else
    echo -e "${RED}  graphviz (dot) 未安裝,跳過 SVG 產生${NC}"
    echo -e "${RED}  安裝: sudo apt install graphviz${NC}"
fi
surya describe src/VulnerableVault.sol 2>&1 | tee reports/09-functions.txt
echo ""

# ───────────────────────────────────────────
# Step 7: Foundry invariant test
# ───────────────────────────────────────────
echo -e "${GREEN}[Step 7] Foundry Invariant Test${NC}"
echo -e "${YELLOW}  ├─ 一般情況(預期 PASS)${NC}"
forge test --match-contract VulnerableVaultInvariantTest -vvv 2>&1 \
    | tee reports/10-invariant-pass.txt || true
echo ""
echo -e "${YELLOW}  └─ 觸發業務邏輯漏洞(漏洞 #6)${NC}"
forge test --match-contract TriggerBusinessLogicBug -vvv 2>&1 \
    | tee reports/11-business-logic-bug.txt
echo ""

# ───────────────────────────────────────────
# 結論
# ───────────────────────────────────────────
echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Demo Complete                             ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
echo ""
echo "所有結果已存入 reports/ 目錄："
ls -la reports/
echo ""
echo "下一步：對照 DEMO-GUIDE.md，逐張截圖整理"
echo "       填寫 RESULTS-SUMMARY.md 的對照表"
