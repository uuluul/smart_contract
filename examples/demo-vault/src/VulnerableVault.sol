// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title VulnerableVault
 * @notice 教學用合約：故意包含 6 種常見漏洞
 * @dev 僅用於 Demo 智能合約資安檢測工具的能力範圍
 *
 * 漏洞清單（依嚴重度排序）：
 *   #1 Reentrancy (SC05)               — 工具強項，必抓
 *   #2 tx.origin authentication (SC01) — 工具強項，必抓
 *   #3 Unchecked low-level call (SC06) — 工具強項，必抓
 *   #4 Weak randomness (SC09)          — 工具強項，必抓
 *   #5 Missing zero address check      — 工具中等，多數能抓
 *   #6 Business logic invariant break  — 工具盲點，需人工分析 ⭐
 */
contract VulnerableVault {
    mapping(address => uint256) public balances;
    address public owner;
    uint256 public totalSupply;

    event Deposit(address indexed user, uint256 amount);
    event Withdraw(address indexed user, uint256 amount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    constructor() {
        owner = msg.sender;
    }

    /// @notice 存款（正常功能）
    function deposit() external payable {
        balances[msg.sender] += msg.value;
        totalSupply += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    // ═════════════════════════════════════════════════════════════
    // 漏洞 #1：Reentrancy (SC05 - Reentrancy Attacks)
    // 工具預期：Slither、Mythril、Aderyn 都會抓到
    // ═════════════════════════════════════════════════════════════
    function withdraw() external {
        uint256 bal = balances[msg.sender];
        require(bal > 0, "Insufficient");

        // ❌ 違反 Checks-Effects-Interactions：外部呼叫在狀態更新之前
        (bool sent,) = msg.sender.call{value: bal}("");
        require(sent, "Send failed");

        balances[msg.sender] = 0;
        totalSupply -= bal;

        emit Withdraw(msg.sender, bal);
    }

    // ═════════════════════════════════════════════════════════════
    // 漏洞 #2：tx.origin authentication (SC01 - Access Control)
    // 工具預期：Slither、Aderyn 必抓
    // ═════════════════════════════════════════════════════════════
    function adminWithdraw(uint256 amount) external {
        // ❌ 使用 tx.origin 進行權限驗證，可被 phishing 攻擊
        require(tx.origin == owner, "Not owner");
        payable(msg.sender).transfer(amount);
    }

    // ═════════════════════════════════════════════════════════════
    // 漏洞 #3：Unchecked low-level call (SC06 - Unchecked External Calls)
    // 工具預期：Slither、Aderyn、forge build (內建 lint) 必抓
    // ═════════════════════════════════════════════════════════════
    function sendBonus(address recipient, uint256 amount) external {
        require(msg.sender == owner, "Not owner");

        // ❌ 沒檢查回傳值 sent
        recipient.call{value: amount}("");
    }

    // ═════════════════════════════════════════════════════════════
    // 漏洞 #4：Weak randomness (SC09 - Insecure Randomness)
    // 工具預期：Slither (weak-prng detector) 必抓
    // ═════════════════════════════════════════════════════════════
    function lottery() external view returns (uint256) {
        // ❌ 用可預測的鏈上資料當亂數來源
        return uint256(keccak256(abi.encode(
            block.timestamp,
            block.prevrandao,
            msg.sender
        ))) % 100;
    }

    // ═════════════════════════════════════════════════════════════
    // 漏洞 #5：Missing zero address check
    // 工具預期：Slither、Aderyn 會抓到（Low severity）
    // ═════════════════════════════════════════════════════════════
    function transferOwnership(address newOwner) external {
        require(msg.sender == owner, "Not owner");

        // ❌ 沒檢查 newOwner != address(0)，可能永久失去 owner 權限
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    // ═════════════════════════════════════════════════════════════
    // 漏洞 #6：Business Logic Invariant Break  ⭐ 工具盲點
    // 工具預期：Slither/Mythril/Aderyn 完全抓不到
    //         僅 Foundry invariant test + 人工分析能發現
    //
    // 漏洞說明：
    //   合約應永遠維持 invariant：totalSupply == sum(balances)
    //   但 emergencyReset 直接清零 totalSupply 而不退還 balances
    //   結果：用戶 balances 紀錄仍存在，但實際 ETH 已不見
    // ═════════════════════════════════════════════════════════════
    function emergencyReset() external {
        require(msg.sender == owner, "Not owner");

        // ❌ 業務邏輯錯誤：破壞 invariant
        //    工具無法判斷這是 bug，因為從程式碼層看完全合法
        totalSupply = 0;
    }

    // ═════════════════════════════════════════════════════════════
    // 供 invariant test 使用的輔助函式
    // ═════════════════════════════════════════════════════════════
    function getBalance(address user) external view returns (uint256) {
        return balances[user];
    }

    receive() external payable {
        balances[msg.sender] += msg.value;
        totalSupply += msg.value;
    }
}
