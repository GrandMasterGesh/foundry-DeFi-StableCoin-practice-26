 //SPDX-License-Identifier:MIT
pragma solidity ^0.8.19;

 import{Script} from "../lib/forge-std/src/Script.sol";
  import {DecentralizedStableCoin} from"../src/DecentralizedStableCoin.sol";
  import {DSCEngine} from "../src/DSCEngine.sol";
  import {HelperConfig} from "./HelperConfig.s.sol";

contract DeployDSC is Script {
    address[] public priceFeedAddresses; 
    address[] public tokenAddresses;

  function run() external returns(DecentralizedStableCoin,DSCEngine,HelperConfig) {
     HelperConfig config = new HelperConfig();

   (address wethUsdPriceFeed, address wbtcUsdPriceFeed, address weth, address wbtc, uint256 deployerKey) =
          config.activeNetworkConfig();
        tokenAddresses = [weth, wbtc];
        priceFeedAddresses = [wethUsdPriceFeed, wbtcUsdPriceFeed];

   vm.startBroadcast();
   DecentralizedStableCoin dsc = new DecentralizedStableCoin();
   DSCEngine dsce = new DSCEngine(tokenAddresses,priceFeedAddresses,address(dsc));
     dsc.transferOwnership(address(dsce));
   vm.stopBroadcast();
  return(dsc,dsce,config);
  }
}
// //
// pragma solidity ^0.8.19;

// import { Script } from "forge-std/Script.sol";
// import { HelperConfig } from "./HelperConfig.s.sol";
// import { DecentralizedStableCoin } from "../src/DecentralizedStableCoin.sol";
// import { DSCEngine } from "../src/DSCEngine.sol";

// contract DeployDSC is Script {
//     address[] public tokenAddresses;
//     address[] public priceFeedAddresses;

//     function run() external returns (DecentralizedStableCoin, DSCEngine, HelperConfig) {
//         HelperConfig helperConfig = new HelperConfig(); // This comes with our mocks!

//         (address wethUsdPriceFeed, address wbtcUsdPriceFeed, address weth, address wbtc, uint256 deployerKey) =
//             helperConfig.activeNetworkConfig();
//         tokenAddresses = [weth, wbtc];
//         priceFeedAddresses = [wethUsdPriceFeed, wbtcUsdPriceFeed];

//         vm.startBroadcast(deployerKey);
//         DecentralizedStableCoin dsc = new DecentralizedStableCoin();
//         DSCEngine dsce= new DSCEngine(tokenAddresses, priceFeedAddresses, address(dsc));
//         dsc.transferOwnership(address(dsce));
//         vm.stopBroadcast();
//         return (dsc, dscEngine, helperConfig);
//     }
// }