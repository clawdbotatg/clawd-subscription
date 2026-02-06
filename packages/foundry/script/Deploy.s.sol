//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDSubscription } from "./DeployCLAWDSubscription.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDSubscription d = new DeployCLAWDSubscription(); d.run(); }
}
