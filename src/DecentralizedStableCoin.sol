// SPDX-License-Identifier:MIT
pragma solidity ^0.8.19;
// Layout of Contract:
// version
// imports
// interfaces, libraries, contracts
// errors
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// view & pure functions
/* 
* title DecentralizedStableCoin
*@author GrandMasterGesh
*Collateral: Exogenous (ETH&BTC)
*Minting : Algorithmic
* Relative Stability : Pegged to USD
*
* This is a contract meant to be governed by DSCEngine 
  and it is an ERC20 token that can be minted and 
  burned by the DSCEngine smart contract..


 */

import {ERC20Burnable, ERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import {Ownable} from "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
 contract DecentralizedStableCoin is ERC20Burnable, Ownable {
    error DecentralizedStableCoin__AmountMustBeMoreThenZero();
    error DecentralizedStableCoin__BurnAmountExeedsBalance();
    error DecentralizedStableCoin__NotZeroAddress();
    error DecentralizedStableCoin__MustNotBeZero();

    constructor() ERC20("DecentralizedStableCoin", "DSC") Ownable( address(msg.sender)) { }

    function burn(uint256 _amount) public override onlyOwner {
        uint256 balance = balanceOf(msg.sender);
        if (_amount <= 0) {
            revert DecentralizedStableCoin__AmountMustBeMoreThenZero();
        }
        if (balance <_amount) {
            revert DecentralizedStableCoin__BurnAmountExeedsBalance();
        }
        super.burn(_amount);
    }

    function mint(address _to, uint256 _amount) external onlyOwner returns (bool) {
        if (_to == address(0)) {
            revert DecentralizedStableCoin__NotZeroAddress();
        }
        if (_amount <= 0) {
            revert DecentralizedStableCoin__AmountMustBeMoreThenZero();
        }
        _mint(_to, _amount);
        return true;
    }
}
