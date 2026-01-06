// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "../../lib/forge-std/src/Test.sol";
import {DeployDSC} from "../../script/DeployDSC.s.sol";
import {DecentralizedStableCoin} from "../../src/DecentralizedStableCoin.sol";
import {DSCEngine} from "../../src/DSCEngine.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {ERC20Mock} from "../mocks/ERC20Mock.sol";
import {MockV3Aggregator} from "../mocks/MockV3Aggregator.sol";

contract DSCEngineTest is Test {
        DeployDSC deployer;
        DecentralizedStableCoin public  dsc;
         DSCEngine public dsce;
         HelperConfig public  config;
         address public ethUsdPriceFeed;
         address public weth;
         address public btcUsdPriceFeed;
         address public wbtc;
         uint256 public deployerKey;
         
         uint256 amountCollateral = 10 ether;
         uint256 amountToMint = 100 ether;

         address public USER = makeAddr("USER");
         uint256 public constant AMOUNT_COLLATERAL = 10 ether; 
         uint256 public constant STARTING_ERC20_BALANCE = 10 ether;

    function setUp() public{
        deployer= new DeployDSC();
        (dsc,dsce,config)= deployer.run();
        (ethUsdPriceFeed, btcUsdPriceFeed, weth, wbtc,deployerKey) = config.activeNetworkConfig();
       ERC20Mock(weth).mint(USER,STARTING_ERC20_BALANCE); 
    }
    ////////////////////////////////
   ///// Constructor Tests ////////
  ////////////////////////////////
  address[] public tokenAddresses;
  address[] public priceFeedAddresses;
 function testRevertsWhenTokenLAddressesLengthDoesNotMatchPriceFeedAddressesLength()  public{
     tokenAddresses.push(weth);
     priceFeedAddresses.push(ethUsdPriceFeed);
     priceFeedAddresses.push(btcUsdPriceFeed);
 vm.expectRevert(DSCEngine.DSCEngine__TokenAddressesAndPriceFeedAddressesMustBeTheSameLength.selector);
 new DSCEngine(tokenAddresses,priceFeedAddresses,address(dsc));

 }
           /*\
          /|||\
         //|||\\
        ///|||\\\
       ////|||\\\\   
      //////|\\\\\\
     / Price Tests \ 
     \\\\\\\|///////
      \\\\\\|//////
       \\\\\|/////
        \\\||>///
         \\|||//
          \|||/
           \*/

    function testGetUsdValue() public view{
uint256 ethAmount = 15e18;
//15e18*2000/ETH = 30 000e18; 
uint256 ethExpected = 30000e18;
uint256 actualUsd = dsce.getUsdValue(weth,ethAmount);
assertEq(ethExpected,actualUsd); 

    }
    function testGetTokenAmountFromUsd()public view{
        uint256 usdAmount = 100 ether;
        //$2000 / ETH,$100
        uint256 expectedWeth = 0.05 ether;
        uint256 actualWeth = dsce.getTokenAmountFromUsd(weth,usdAmount);
        assertEq(expectedWeth,actualWeth);


    }
    //////////////////////////////////////
    /////// Deposit Collateral Tests ////
    ////////////////////////////////////

    function testRevertsIfCollateralZero() public {
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(dsce),AMOUNT_COLLATERAL);
        vm.expectRevert(DSCEngine.DSCEngine__NeedsMoreThenZero.selector);
        dsce.depositCollateral(weth,0);
        vm.stopPrank();
    }
   function testRevertsWithUnapprovedCollateral() public {
    ERC20Mock ranToken =new ERC20Mock("RAN","RAN",USER,AMOUNT_COLLATERAL);
    vm.startPrank(USER);
    vm.expectRevert( DSCEngine.DSCEngine__NotAllowedToken.selector);
    dsce.depositCollateral(address(ranToken),AMOUNT_COLLATERAL);
   }
modifier depositedCollateral(){
    vm.startPrank(USER);
    ERC20Mock(weth).approve(address(dsce),AMOUNT_COLLATERAL);
    dsce.depositCollateral(weth,AMOUNT_COLLATERAL);
    vm.stopPrank();
    _;
}function testcanDepositCollateralwithoutMinting() public depositedCollateral {
    uint256 userBalance = dsc.balanceOf(USER);
    assertEq(userBalance,0);
} 

 function testCanDepositCollateralAndGetAccountInfo() public depositedCollateral{
    (uint256 totalDscMinted,uint256 collateralValueInUsd)= dsce.getAccountInformation(USER);
    uint256 expectedTotalDscMinted=0;
    uint256 expectedDepositAmount = dsce.getTokenAmountFromUsd(weth,
    collateralValueInUsd);
    assertEq(totalDscMinted,expectedTotalDscMinted);
    assertEq(AMOUNT_COLLATERAL,expectedDepositAmount);


 }

 ///////////////////////////////////////////
 //////  DepositCollateralAndMintDsc Tests/ 
 /////////////////////////////////////////

function testRevertsIfMintedDscBreaksHealthFactor() public  {
    (,int256 price,,,)= MockV3Aggregator(ethUsdPriceFeed).latestRoundData();
    amountToMint=(amountCollateral*(uint256(price)*dsce.getAdditionalFeedPrecision()))/dsce.getPrecision();
    vm.startPrank(USER);
    ERC20Mock(weth).approve(address(dsce),amountCollateral);
    
    uint256 expectedHealthFactor = 
       dsce.calculateHealthFactor(dsce.getUsdValue(weth,amountCollateral),amountToMint);
    vm.expectRevert(abi.encodeWithSelector(DSCEngine.DSCEngine__BreaksHealthFactor.selector,expectedHealthFactor));
    dsce.depositCollateralAndMintDsc(weth,amountCollateral,amountToMint);
    vm.stopPrank();
} 

}