// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import "../contracts/CLAWDSubscription.sol";

contract DeployCLAWDSubscription is ScaffoldETHDeploy {
    function run() external ScaffoldEthDeployerRunner {
        CLAWDSubscription s = new CLAWDSubscription(0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07);
        console.logString(string.concat("CLAWDSubscription deployed at: ", vm.toString(address(s))));
    }
}
