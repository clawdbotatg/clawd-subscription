// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDSubscription.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDSubscriptionTest is Test {
    CLAWDSubscription public sub;
    MockCLAWD public clawd;
    address merchant = address(0xBEEF);
    address alice = address(0xA11CE);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant PRICE = 10_000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        sub = new CLAWDSubscription(address(clawd));
        clawd.transfer(alice, 10e24);
        vm.prank(alice); clawd.approve(address(sub), type(uint256).max);
    }

    function test_CreatePlan() public {
        vm.prank(merchant);
        uint256 id = sub.createPlan("Pro", PRICE, 30 days);
        assertEq(id, 0);
        (address m, string memory name,,,) = sub.plans(0);
        assertEq(m, merchant); assertEq(name, "Pro");
    }

    function test_Subscribe() public {
        vm.prank(merchant); sub.createPlan("Pro", PRICE, 30 days);
        uint256 merchantBefore = clawd.balanceOf(merchant);
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); sub.subscribe(0);
        uint256 burn = PRICE * 300 / 10000;
        assertEq(clawd.balanceOf(merchant), merchantBefore + PRICE - burn);
        assertEq(clawd.balanceOf(DEAD), deadBefore + burn);
    }

    function test_Renew() public {
        vm.prank(merchant); sub.createPlan("Pro", PRICE, 1 days);
        vm.prank(alice); sub.subscribe(0);
        vm.warp(block.timestamp + 2 days);
        vm.prank(alice); sub.renew(0);
        assertEq(sub.totalPayments(), 2);
    }

    function test_RevertRenewEarly() public {
        vm.prank(merchant); sub.createPlan("Pro", PRICE, 30 days);
        vm.prank(alice); sub.subscribe(0);
        vm.prank(alice);
        vm.expectRevert(bytes("Not due"));
        sub.renew(0);
    }

    function test_Cancel() public {
        vm.prank(merchant); sub.createPlan("Pro", PRICE, 30 days);
        vm.prank(alice); sub.subscribe(0);
        vm.prank(alice); sub.cancel(0);
    }

    function test_RevertDoubleSub() public {
        vm.prank(merchant); sub.createPlan("Pro", PRICE, 30 days);
        vm.prank(alice); sub.subscribe(0);
        vm.prank(alice);
        vm.expectRevert(bytes("Already subbed"));
        sub.subscribe(0);
    }
}
