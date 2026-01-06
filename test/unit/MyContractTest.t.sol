// // SPDX-License-Identifier:MIT
// pragma solidity ^0.8.19;

// import {MyContract} from"../../src/MyContract.sol";
// import {StdInvariant} from "../../lib/forge-std/src/StdInvariant.sol";
// import {Test} from "../../lib/forge-std/src/Test.sol";

// contract MyContractTest  is StdInvariant, Test{
    
//     MyContract exampleContract;

//     function setUp() public {
//   exampleContract = new MyContract();
//   targetContract(address(exampleContract));//targetContract=> StdInvariant f()
  
//       }
//     function testIAlwaysGetZeroUnit() public{
//         uint256 data=0;
//         exampleContract.doStuff(data);
//         assert(exampleContract.shouldAlwaysBeZero()==0);

//     }
        
//     function testIAlwaysGetZeroFuzz(uint256 data) public{
//         exampleContract.doStuff(data);
//         assert(exampleContract.shouldAlwaysBeZero()==0);
//         }
//         function testIAlwaysGetZeroStateful()public {
//           uint256 data=7;
//         exampleContract.doStuff(data);
//  assert(exampleContract.shouldAlwaysBeZero()==0);
//          data=0;
//         exampleContract.doStuff(data);
//         assert(exampleContract.shouldAlwaysBeZero()==0);


//         }
// }