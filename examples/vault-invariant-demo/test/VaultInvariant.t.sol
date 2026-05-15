// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/Vault.sol";

contract Handler is Test {
    Vault public vault;
    address[] public actors;

    uint256 public ghost_totalDeposited;
    uint256 public ghost_totalWithdrawn;

    constructor(Vault _vault) {
        vault = _vault;
        for (uint i = 0; i < 5; i++) {
            address actor = makeAddr(string(abi.encodePacked("actor", i)));
            actors.push(actor);
            vm.deal(actor, 1000 ether);
        }
    }

    function deposit(uint256 actorSeed, uint256 amount) public {
        address actor = actors[actorSeed % actors.length];
        amount = bound(amount, 0, actor.balance);
        vm.prank(actor);
        vault.deposit{value: amount}();
        ghost_totalDeposited += amount;
    }

    function withdraw(uint256 actorSeed, uint256 amount) public {
        address actor = actors[actorSeed % actors.length];
        uint256 bal = vault.balances(actor);
        if (bal == 0) return;
        amount = bound(amount, 0, bal);
        vm.prank(actor);
        vault.withdraw(amount);
        ghost_totalWithdrawn += amount;
    }
}

contract VaultInvariantTest is Test {
    Vault public vault;
    Handler public handler;

    function setUp() public {
        vault = new Vault();
        handler = new Handler(vault);
        targetContract(address(handler));
    }

    function invariant_eth_balance() public view {
        assertEq(address(vault).balance, vault.totalSupply());
    }

    function invariant_solvency() public view {
        assertEq(
            vault.totalSupply(),
            handler.ghost_totalDeposited() - handler.ghost_totalWithdrawn()
        );
    }
}
