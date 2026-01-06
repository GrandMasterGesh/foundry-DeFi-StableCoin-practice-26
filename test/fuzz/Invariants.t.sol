// SPDX-License-Identifier:MIT
pragma solidity ^0.8.19;
import {Test,console} from "../../lib/forge-std/src/Test.sol";
import {StdInvariant} from "../../lib/forge-std/src/StdInvariant.sol";
import {DeployDSC} from "../../script/DeployDSC.s.sol";
import {DSCEngine} from "../../src/DSCEngine.sol";
import {DecentralizedStableCoin} from "../../src/DecentralizedStableCoin.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {ERC20,IERC20} from "../../lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import {Handler} from "./Handler.t.sol";

// 1. the total supply of DSE should be less then the collateral
// 2. Getter view functions should never revert

contract Invariants is StdInvariant,Test {
DeployDSC deployer;
DSCEngine dsce;
DecentralizedStableCoin dsc;
HelperConfig config; 
address weth;
address wbtc;
Handler handler;
 
function setUp () external {
deployer = new DeployDSC();
(dsc,dsce,config) = deployer.run();//deployer.run(dsc,config,dsce)
(,,weth,wbtc,) = config.activeNetworkConfig();
handler = new Handler(dsce,dsc);
targetContract(address(handler)); //<=> targetContract(address(dsce));

}
// Don't call redeemCollateral() unless there is a collateral to redeem


function invariant_protocolMustHaveMoreValueThenTotalSupply() public view {
//get the value of all the collateral in the protocol
//& compare it to all the dept(dsc)
uint256 totalSupply = dsc.totalSupply();
uint256 totalWethDeposited= IERC20(weth).balanceOf(address(dsce));
uint256 totalBtcDeposited= IERC20(wbtc).balanceOf(address(dsce));

uint256 wethValue= dsce.getUsdValue(weth,totalWethDeposited);
uint256 wbtcValue= dsce.getUsdValue(wbtc,totalBtcDeposited);

console.log("wethValue",wethValue);
console.log("wbtcValue",wbtcValue);
console.log("totalSupply",totalSupply);
console.log("timesMintIsCalled",handler.timesMintIsCalled());
// console.log("timesMintIsCalled",handler.timesMintIsCalled);
assert(wethValue+wbtcValue>=totalSupply);

}
function invariant_gettersShouldNotRevert() public view{
     dsce.getLiquidationBonus();
     dsce.getPrecision();
}
}