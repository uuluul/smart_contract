// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/VulnerableVault.sol";

/**
 * @title Handler
 * @notice 引導 fuzzer 做有意義的操作序列
 */
contract Handler is Test {
    VulnerableVault public vault;
    address[] public actors;
    uint256 public ghost_totalDeposited;
    uint256 public ghost_totalWithdrawn;

    constructor(VulnerableVault _vault) {
        vault = _vault;
        // 建立 3 個 actor
        for (uint i = 0; i < 3; i++) {
            address actor = makeAddr(string(abi.encodePacked("actor", i)));
            actors.push(actor);
            vm.deal(actor, 100 ether);
        }
    }

    function deposit(uint256 actorSeed, uint256 amount) public {
        address actor = actors[actorSeed % actors.length];
        amount = bound(amount, 0, actor.balance);

        vm.prank(actor);
        vault.deposit{value: amount}();

        ghost_totalDeposited += amount;
    }

    function withdraw(uint256 actorSeed) public {
        address actor = actors[actorSeed % actors.length];
        uint256 bal = vault.balances(actor);
        if (bal == 0) return;

        vm.prank(actor);
        try vault.withdraw() {
            ghost_totalWithdrawn += bal;
        } catch {
            // reentrancy 攻擊路徑會 revert
        }
    }
}

/**
 * @title VulnerableVaultInvariantTest
 * @notice 用 Foundry invariant test 驗證 vault 應有的不變量
 *
 * 預期結果：
 *   invariant_solvency 會 PASS（一般情況下）
 *   但若呼叫 emergencyReset() 後，invariant 會 FAIL
 *   ⭐ 這就是漏洞 #6：工具看不到，但 invariant test 可以抓到
 */
contract VulnerableVaultInvariantTest is Test {
    VulnerableVault public vault;
    Handler public handler;

    function setUp() public {
        vault = new VulnerableVault();
        handler = new Handler(vault);
        targetContract(address(handler));
    }

    /// @notice Invariant：合約持有的 ETH 必須等於 totalSupply
    function invariant_eth_balance() public view {
        assertEq(
            address(vault).balance,
            vault.totalSupply(),
            "ETH balance mismatch with totalSupply"
        );
    }

    /// @notice Invariant：totalSupply 必須等於累積存款減去累積提款
    function invariant_solvency() public view {
        assertEq(
            vault.totalSupply(),
            handler.ghost_totalDeposited() - handler.ghost_totalWithdrawn(),
            "Solvency violated"
        );
    }
}

/**
 * @title TriggerBusinessLogicBug
 * @notice 故意觸發漏洞 #6 來證明 invariant test 能抓到「工具盲點」
 */
contract TriggerBusinessLogicBug is Test {
    VulnerableVault public vault;
    address public alice = address(0xA11CE);

    function setUp() public {
        vault = new VulnerableVault();
        vm.deal(alice, 10 ether);

        // Alice 存 5 ETH
        vm.prank(alice);
        vault.deposit{value: 5 ether}();
    }

    function test_emergencyResetBreaksInvariant() public {
        // 攻擊前：invariant 滿足
        assertEq(address(vault).balance, vault.totalSupply());
        assertEq(vault.totalSupply(), 5 ether);

        // Owner 呼叫 emergencyReset（漏洞 #6）
        vault.emergencyReset();

        // 攻擊後：invariant 被破壞！
        //   vault 仍持有 5 ETH（address(vault).balance）
        //   但 totalSupply == 0
        //   Alice 的 balances[alice] 仍是 5 ether（紀錄錯誤）
        assertEq(address(vault).balance, 5 ether);
        assertEq(vault.totalSupply(), 0);
        assertEq(vault.balances(alice), 5 ether);

        // 這個 assertion 會 FAIL，證明 invariant 被破壞
        // assertEq(address(vault).balance, vault.totalSupply());
        //   ↑ 取消註解可看 FAIL
    }
}
