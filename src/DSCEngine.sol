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
* title DSCEngine
*@author GrandMasterGesh

     *Minting : Algorithmic
    * Relative Stability : Pegged to USD

*- This stable coin has the properties:
    -Exogenous collateral
     -USD pegged
    -Algorithmicaly Stable
      *This is similar to DAI if DAI had no governance,no fees and eas only backed by wETH and wBTC.
     *This contract os the core of the DSC system. It handles all the logic for mining and redeeming DSC,as well as depositing and withdrawing collateral.
    * This contract is loosely based on MakeDAO,DSS (DAI) system.
    * Our DSC system should allways ne "overovercollateralized".At no point our
     collateral should be less then the value of all $USD backed  DSCs
    

*/
//////////////////////////////
///////////    Imports  //////
////////////////////////////
import {DecentralizedStableCoin} from "./DecentralizedStableCoin.sol";
import {ReentrancyGuard} from "../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import {AggregatorV3Interface} from "../lib/chainlink-brownie-contracts/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";
import {OracleLib} from "./libraries/OracleLib.sol";

contract DSCEngine is ReentrancyGuard {
    //////////////////////////////
    ///////////    Errors  //////
    ////////////////////////////
    error DSCEngine__NeedsMoreThenZero();
    error DSCEngine__TokenAddressesAndPriceFeedAddressesMustBeTheSameLength();
    error DSCEngine__NotAllowedToken();
    error DSCEngine__TransferFailed();
    error DSCEngine__BreaksHealthFactor(uint256 userHealthFactor);
    error DSCEngine__MintingFailed();
    error DSCEngine__HealthFactorNotImproved();
    error DSCEngine__HealthFactorOk();
    ////////////////////////////////
   //   Types  ////////////////
  ////////////////////////

using OracleLib for AggregatorV3Interface;


                  /*
                 //\\
                //\\\\
               //\\\\\\
              ////\\\\\\
             ////\\\\\\\\
            ///////\\\\\\\
           /////\\\\\\\\\\\
          ///////\\\\\\\\\\\
         || State Variables||
         \\\\\\\\\///////////
                 ||
                 ||
                \*/
     // s_priceFeeds -> mapping array of allowed tokens
mapping(address token => address pricefeed) private s_priceFeeds;
 
    DecentralizedStableCoin private immutable i_dsc;
    
    mapping(address user => mapping(address token => uint256 amount))
     private s_collateralDeposited;
    
    mapping(address user => uint256 amountDscMinted) private s_DSCMinted;
    
    address[] private s_collateralTokens;
    uint256 private constant ADDITIONAL_FEED_PRECISION = 1e10;
    uint256 private constant PRECISION = 1e18;
    uint256 private constant LIQUIDATION_THRESHOLD=50;//= 200% collateralized over minted DSC 
    uint256 private constant LIQUIDATION_PRECISION=100;
    uint256 private constant MIN_HEALTH_FACTOR = 1e18;
    uint256 private constant LIQUIDATION_BONUS = 10;



                /*.
             .//|||\:.
          .//|||||||||\:.
       .://|||||||||||||||\.
     ./|||||||||||||||||||||\.
    //||||||||||||||||||||||||\
    \\\\\\\\\   Events  ///////
     '\\\\\\\\\\\\///////////'
        '\\\\\\\\\/////////'
           ':\\\\\//////:'
              \       /
                 \ */

    event CollateralDeposited(address indexed user, address indexed token, uint256 indexed amount);
   
    event CollateralRedeemed(address indexed redeemedFrom,address indexed redeemedTo,address indexed token,uint256  amount );
/*         __________________
          //////////\\\\\\\\\\    
        ////////////\\\\\\\\\\\\
       ::::::::::::::::::::::::::
        \|||||| Modifiers |||||/
         \|||||||||||||||||||//
           '''''''''''''''''           */
    modifier isAllowedToken(address token) {
        if (s_priceFeeds[token] == address(0)) {
            revert DSCEngine__NotAllowedToken();
        }
        _;
    }

    modifier moreThenZero(uint256 amount) {
        if (amount == 0) {
            revert DSCEngine__NeedsMoreThenZero();
        }
        _;
    }//     .
           /*\  '
          //|\\     '
         //|||\\        '
        ///|||\\\          ' 
       ////|||\\\\             . 
      //////|\\\\\\        . .' 
     /  functions  \   . : :' 
     \\\\\\\|///////.: : :' 
      \\\\\\|//////: : :'
       \\\\\|/////: ::'
        \\\|||///: :'
         \\|||//:.'
          \\|//.'
           \|/'     
//          '   */
    constructor(
        address[] memory tokenAddresses, 
        address[] memory priceFeedAddresses,
        address dscAddress) {
        //USD Price Feeds
        //For example ETH/USD,BTC/USD...
        
        if (tokenAddresses.length != priceFeedAddresses.length) {
            revert DSCEngine__TokenAddressesAndPriceFeedAddressesMustBeTheSameLength();
        }
        for (uint256 i = 0; i < tokenAddresses.length; i++) {
            s_priceFeeds[tokenAddresses[i]] = priceFeedAddresses[i];
            s_collateralTokens.push(tokenAddresses[i]);
        }
        i_dsc = DecentralizedStableCoin(dscAddress);
    }

    ///////////////////////////////////////////
    ///////////    External functions  ///////
    /////////////////////////////////////////
/*
* @param tokenCollateralAddress The address of the token to deposit as collateral
* @param amountCollateral The amount of collateral to deposit
* @paral amountDscToMint The amount of decentralized Stable Coin to mint
* @notice this finction will deposit & mint i n one transaction
*/
    function depositCollateralAndMintDsc(
        address tokenCollateralAddress,
        uint256 amountCollateral,
        uint256 amounttDscToMint)  external  {
        
        depositCollateral(tokenCollateralAddress,amountCollateral);
        mintDsc(amounttDscToMint);

    }    
// @params token collateralAddress the collateral address to redeem
// @params amountCollateral The amount to redeem
 // @params amountDscToBurn the ampunt to burn
// This function burns DSC and redeems underlying collateral in one transaction 

    function redeemCollateralForDsc(
        address tokenCollateralAddress, 
    uint256 amountCollateral,
    uint256 amountDscToBurn) external {
        burnDsc(amountDscToBurn);
 redeemCollateral(tokenCollateralAddress, amountCollateral);
     // redeemCollateral() already checks the health factor
    
    }
    
    //1. Check health factor 
    // 2. Revert if not
function redeemCollateral (
        address tokenCollateralAddress,
        uint256 amountCollateral
    ) public moreThenZero(amountCollateral)
    nonReentrant {
  _redeemCollateral(msg.sender,msg.sender,tokenCollateralAddress, amountCollateral);
   _revertIfHealthFactorIsBroken(msg.sender);
    }

    function burnDsc(uint256 amount) public  moreThenZero(amount){
       _burnDsc(amount,msg.sender,msg.sender);
       _revertIfHealthFactorIsBroken(msg.sender);//may be - not necessary..
    
    }
    //1. $100 in ETH backing $50 DSC ->OK
    // 2. if $75 in ETH are backung $50 DSC -> reached the
    //  % 150 overcollateralized threshold >> liquidate !!
     //  - Liquidator pays the %75 ,burns the DSC and gets paid!!
     // @params collateral=> the ERC20 collateral address to liquidate from user 
    //   @param user: The user who is insolvent. They have to have a
    // -  _healthFactor below MIN_HEALTH_FACTOR
    //   @param debtToCover: The amount of DSC you want to burn to cover 
    // - the user's debt.
    //  @notice: You can partially liquidate a user.
    //  s @notice: You will get a 10% LIQUIDATION_BONUS for taking 
    // - the user's funds.
    //  @notice: This function working assumes that the protocol will be
    //  roughly 150% overcollateralized in order for this to work.
    // 
    //  @notice: A known bug would be if the protocol was only 100% 
    // collateralized, we wouldn't be able to liquidate anyone.
    //  For example, if the price of the collateral plummeted before
    // - anyone could be liquidated.
    
     function liquidate(address collateral,address user,uint256 debtToCover) external
      moreThenZero(debtToCover) 
      nonReentrant{
     //need to check the user's health factor
     uint256 startingUserHealthFactor = _healthFactor(user);
     if(startingUserHealthFactor>=MIN_HEALTH_FACTOR){
        revert DSCEngine__HealthFactorOk();
     }
     uint256 tokenAmountFromDebtCovered = getTokenAmountFromUsd(collateral,debtToCover);
uint256 bonusCollateral=(tokenAmountFromDebtCovered*LIQUIDATION_BONUS)/LIQUIDATION_PRECISION; 
  uint256 totalCollateralToRedeem= tokenAmountFromDebtCovered+bonusCollateral;
    _redeemCollateral(user,msg.sender,collateral,totalCollateralToRedeem);
    _burnDsc(debtToCover,user,msg.sender);
    uint256 endingUserHealthFactor = _healthFactor(user);
    if(endingUserHealthFactor <= startingUserHealthFactor){
        revert DSCEngine__HealthFactorNotImproved();
    }
           _revertIfHealthFactorIsBroken(msg.sender);

    }
     ///////////////////////////////////////////
    ///////////    Public functions  //////
    /////////////////////////////////////////
    function depositCollateral( 
         address tokenCollateralAddress,
         uint256 amountCollateral)
        public
        moreThenZero(amountCollateral)
        isAllowedToken(tokenCollateralAddress)
        nonReentrant
    {
        s_collateralDeposited[msg.sender][tokenCollateralAddress] += amountCollateral;
        emit CollateralDeposited(msg.sender, tokenCollateralAddress, amountCollateral);
        bool success = IERC20(tokenCollateralAddress).transferFrom(msg.sender, address(this), amountCollateral);
        if (!success) {
            revert DSCEngine__TransferFailed();
        }
    }
    //Check if the collateral value is greater then the DSC value
    // -Price check
    /*
    *@params  ammountToMintDsc. The amount of decentralized stable coin to nint
    *@notice They nust have more collateral value then the min threshold 
    *@params amountCollateral- the amount of collateral to withdraw
    */
    function mintDsc(uint256 amountDscToMint) public 
       moreThenZero( amountDscToMint) 
       nonReentrant {
        s_DSCMinted[msg.sender] += amountDscToMint;
        _revertIfHealthFactorIsBroken(msg.sender);
        bool minted = i_dsc.mint(msg.sender,amountDscToMint);
      if(!minted){
        revert DSCEngine__MintingFailed();
      }
    }
     ////////////////////////////////
    ///////  Private functions  ////
    ///////////////////////////////
    // function getHealthFactor() external view {}

function _redeemCollateral( address from,address to,
  address tokenCollateralAddress,uint256 amountCollateral)
          private {
   s_collateralDeposited[from][tokenCollateralAddress] -=amountCollateral;
     emit CollateralRedeemed(from,to,tokenCollateralAddress,amountCollateral);
     bool success = IERC20(tokenCollateralAddress).transfer(to,amountCollateral);
    if(!success){
        revert DSCEngine__TransferFailed(); 
    }
     
 }
 function _burnDsc(uint256 amountDscToBurn,address onBehalfOf,address DscFrom) public  moreThenZero(amountDscToBurn){
         s_DSCMinted[onBehalfOf] -= amountDscToBurn;
        bool success = i_dsc.transferFrom(DscFrom,address(this),amountDscToBurn);
//
        if(!success){
            revert DSCEngine__TransferFailed();
        }
        i_dsc.burn(amountDscToBurn);
       _revertIfHealthFactorIsBroken(msg.sender);//may be - not necessary..
    
    }
     ////////////////////////////////////////////////////////
    ///////  Private & Internal view & pure functions  ////
    //////////////////////////////////////////////////////

/*
@dev low -level internal functions : do not call unless 
the function calling it has already checked for health factor being broken

 */ 
    function _getAccountInformation(address user)
        private
        view
        returns (uint256 totalDscMinted, uint256 collateralValueInUsd)
    {
        totalDscMinted = s_DSCMinted[user];
        collateralValueInUsd = getAccountCollateralValue(user);
    }
     // 1. Returns how close to liquidation the user is
     // by checking The DSC minted and the total collateral VALUE
     // 2. If it gets below 1. it could be liquidated
     
    function _healthFactor(address user) private view returns (uint256) {
(uint256 totalDscMinted,uint256 collateralValueInUsd)=_getAccountInformation(user);
// uint256 collateralAdjustedForThreshold = (collateralValueInUsd * LIQUIDATION_THRESHOLD)
//              /LIQUIDATION_PRECISION;              
//     return (collateralAdjustedForThreshold*PRECISION) / totalDscMinted ;
return _calculateHealthFactor(totalDscMinted,collateralValueInUsd);
    }

function _getUsdValue(address token, uint256 amount) private view
 returns (uint256) {
 AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);
        (,int256 price,,,) = priceFeed.staleCheckLatestRoundData();
        // 1ETH=$1000 US
        //  The returned value from dhainLink would be 1000 * 1e8
        return ((uint256(price) * ADDITIONAL_FEED_PRECISION) * amount) / PRECISION;
    }
// example $1000 ETH(collateralValueInUsd) * 50(LIQUIDATION_THRESHOLD) --> collateralAdjustedForThreshold / 
// 100 (LIQUIDATION_PRECISION) 
//$150 ETH & 100 DSC
//150*50=7500 7500/100=75 (75/100)=0.75         0.75<1
// $1000 ETH & 100 DSC
// $1000*50=50000 50000/100=500  (500/100)=5     5>1 
   
  // 1. Check if user has enough collateral & 
        //2. Revert if it doesn't
    function _calculateHealthFactor(
        uint256 totalDscMinted,
        uint256 collateralValueInUsd
    )
        internal
        pure
        returns (uint256)
    {
        if (totalDscMinted == 0) return type(uint256).max;
        uint256 collateralAdjustedForThreshold = (collateralValueInUsd * LIQUIDATION_THRESHOLD) / LIQUIDATION_PRECISION;
        return (collateralAdjustedForThreshold * PRECISION) / totalDscMinted;
    }
    function _revertIfHealthFactorIsBroken(address user) internal view {
        uint256 userHealthFactor = _healthFactor(user);
        if(userHealthFactor< MIN_HEALTH_FACTOR){
           revert DSCEngine__BreaksHealthFactor(userHealthFactor);
        }   
    }
    ///////////////////////////////////////////////////////
    ///////  External & Piblic  View & Pure functions  ////
    //////////////////////////// //////////////////////////
        function calculateHealthFactor(
        uint256 totalDscMinted,
        uint256 collateralValueInUsd
    )
        external
        pure
        returns (uint256)
    {    
        
        return _calculateHealthFactor(totalDscMinted, collateralValueInUsd);
    }

//////////////////////////////////////
//// getter functions  /////////////
////////////////////////

     function getAccountInformation(address user) 
      external 
      view
      returns(uint256 totalDscMinted,
              uint256 collateralValueInUsd ){
    // (totalDscMinted,collateralValueInUsd)= _getAccountInformation(user);
    return _getAccountInformation(user);
  }
function getUsdValue(
        address token,
        uint256 amount // in WEI
    )
        external
        view
        returns (uint256)
    {
        return _getUsdValue(token, amount);
    }
    function getTokenAmountFromUsd(
        address token,
        uint256 usdAmountInWei) public view
        returns(uint256 ) { 
 AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);
        (,int256 price,,,) = priceFeed.staleCheckLatestRoundData();
        return (usdAmountInWei*PRECISION)/(uint256(price)*ADDITIONAL_FEED_PRECISION);
    }
    // @notice  Loop through each collateral token ,get the amount they have deposited and map it to
    // @notice the price to get the USD value
    
    function getAccountCollateralValue(address user) public view returns(uint256 totalCollateralValueInUsd) {
        for (uint256 i=0;i<s_collateralTokens.length;i++) {
            address token = s_collateralTokens[i];
            uint256 amount = s_collateralDeposited[user][token];
            totalCollateralValueInUsd += _getUsdValue(token, amount);
             
        }
        return totalCollateralValueInUsd;
    }
   function getHealthFactor(address user) external view returns(uint256){
    return _healthFactor(user);
   }
   function getAdditionalFeedPrecision() external pure returns (uint256){
    return ADDITIONAL_FEED_PRECISION;
   }
    function getPrecision() external pure returns (uint256) {
        return PRECISION;
    }
    function getCollateralTokens() external 
    view returns (address[] memory){
     return s_collateralTokens;
    }
   function getCollateralBalanceOfUser(
        address user,address token)     external view  returns (uint256){
    return s_collateralDeposited[user][token];
   }
 function getLiquidationBonus() external pure  returns(uint256) {
    return LIQUIDATION_BONUS;
 }
  function getCollateralTokenPriceFeed(address token) external view returns (address) {
        return s_priceFeeds[token];
    }
  }
    
    
    
