#!/bin/bash
# scripts/02-static-analysis.sh
# Phase 2: Static Analysis (SAST)
# Usage: ./02-static-analysis.sh <target_dir> <report_dir>

set -e  # 任何指令失敗就停

# === 顏色輸出 ===
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info()  { echo -e "${GREEN}[*]${NC} $1"; }
log_warn()  { echo -e "${YELLOW}[!]${NC} $1"; }
log_error() { echo -e "${RED}[✗]${NC} $1"; }
log_done()  { echo -e "${GREEN}[✓]${NC} $1"; }

# === 參數檢查 ===
if [ $# -lt 2 ]; then
    echo "Usage: $0 <target_dir> <report_dir>"
    echo "Example: $0 ./targets/vault ./reports/2026-05-11_vault"
    exit 1
fi

TARGET="$1"
REPORT_DIR="$2"
PHASE_DIR="${REPORT_DIR}/02-static"

mkdir -p "${PHASE_DIR}"

log_info "Target: ${TARGET}"
log_info "Report: ${PHASE_DIR}"
echo ""

# === 檢查工具是否安裝 ===
check_tool() {
    if ! command -v "$1" &> /dev/null; then
        log_warn "$1 not found, skipping..."
        return 1
    fi
    return 0
}

# === Slither ===
if check_tool slither; then
    log_info "Running Slither..."
    slither "${TARGET}" \
        --json "${PHASE_DIR}/slither.json" \
        2> "${PHASE_DIR}/slither.log" || true
    slither "${TARGET}" \
        --checklist \
        > "${PHASE_DIR}/slither-checklist.md" \
        2>> "${PHASE_DIR}/slither.log" || true
    log_done "Slither complete"
fi

# === Aderyn ===
if check_tool aderyn; then
    log_info "Running Aderyn..."
    (cd "${TARGET}" && aderyn . --output "${PHASE_DIR}/aderyn.md") \
        2> "${PHASE_DIR}/aderyn.log" || true
    log_done "Aderyn complete"
fi

# === Mythril ===
if check_tool myth; then
    log_info "Running Mythril (this may take a while)..."
    for contract in $(find "${TARGET}" -name "*.sol" -not -path "*/node_modules/*" -not -path "*/lib/*"); do
        contract_name=$(basename "${contract}" .sol)
        log_info "  Analyzing ${contract_name}..."
        myth analyze "${contract}" \
            --solv 0.8.24 \
            -o markdown \
            > "${PHASE_DIR}/mythril-${contract_name}.md" \
            2>> "${PHASE_DIR}/mythril.log" || true
    done
    log_done "Mythril complete"
fi

# === Solhint ===
if check_tool solhint; then
    log_info "Running Solhint..."
    solhint "${TARGET}/**/*.sol" \
        > "${PHASE_DIR}/solhint.txt" \
        2> "${PHASE_DIR}/solhint.log" || true
    log_done "Solhint complete"
fi

# === Semgrep ===
if check_tool semgrep; then
    log_info "Running Semgrep..."
    semgrep --config "p/solidity" "${TARGET}" \
        --json \
        > "${PHASE_DIR}/semgrep.json" \
        2> "${PHASE_DIR}/semgrep.log" || true
    log_done "Semgrep complete"
fi

# === Summary ===
echo ""
log_done "Phase 2 complete. Reports saved to: ${PHASE_DIR}"
ls -lh "${PHASE_DIR}"
