// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "../src/Vault.sol";

contract EchidnaVault {
    Vault public vault;
    
    constructor() payable {
        vault = new Vault();
    }
    
    function deposit(uint256 amount) public payable {
        amount = amount % 100 ether;
        if (address(this).balance < amount) return;
        vault.deposit{value: amount}();
    }
    
    function withdraw(uint256 amount) public {
        uint256 bal = vault.balances(address(this));
        if (bal == 0) return;
        amount = amount % (bal + 1);
        vault.withdraw(amount);
    }
    
    // Echidna property: vault 餘額必須等於 totalSupply
    function echidna_eth_balance() public view returns (bool) {
        return address(vault).balance == vault.totalSupply();
    }
    
    receive() external payable {}
}
