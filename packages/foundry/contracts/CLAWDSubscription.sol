// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDSubscription
 * @notice Recurring subscriptions. Pay CLAWD per period. 3% burned per payment.
 */
contract CLAWDSubscription is ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 public constant BURN_BPS = 300; // 3%

    uint256 public nextPlanId;
    uint256 public totalBurned;
    uint256 public totalPayments;

    struct Plan {
        address merchant;
        string name;
        uint256 price;
        uint256 period;
        bool active;
    }

    struct Sub {
        uint256 planId;
        uint256 lastPaid;
        bool active;
    }

    mapping(uint256 => Plan) public plans;
    mapping(address => mapping(uint256 => Sub)) public subs;

    event PlanCreated(uint256 indexed id, address indexed merchant, string name, uint256 price, uint256 period);
    event Subscribed(address indexed user, uint256 indexed planId);
    event PaymentMade(uint256 indexed planId, address indexed user, uint256 amount, uint256 burned);
    event Cancelled(address indexed user, uint256 indexed planId);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function createPlan(string calldata name, uint256 price, uint256 period) external returns (uint256) {
        require(price >= 100 * 1e18, "Min 100");
        require(period >= 1 hours && period <= 365 days, "1h-365d");
        require(bytes(name).length > 0 && bytes(name).length <= 50, "Name 1-50");

        uint256 id = nextPlanId++;
        plans[id] = Plan(msg.sender, name, price, period, true);
        emit PlanCreated(id, msg.sender, name, price, period);
        return id;
    }

    function subscribe(uint256 planId) external nonReentrant {
        Plan storage p = plans[planId];
        require(p.active, "Inactive");
        Sub storage s = subs[msg.sender][planId];
        require(!s.active, "Already subbed");

        _pay(planId, msg.sender);
        s.planId = planId;
        s.active = true;

        emit Subscribed(msg.sender, planId);
    }

    function renew(uint256 planId) external nonReentrant {
        Sub storage s = subs[msg.sender][planId];
        require(s.active, "Not subbed");
        require(block.timestamp >= s.lastPaid + plans[planId].period, "Not due");
        _pay(planId, msg.sender);
    }

    function cancel(uint256 planId) external {
        subs[msg.sender][planId].active = false;
        emit Cancelled(msg.sender, planId);
    }

    function _pay(uint256 planId, address user) internal {
        Plan storage p = plans[planId];
        clawd.safeTransferFrom(user, address(this), p.price);

        uint256 burnAmt = (p.price * BURN_BPS) / 10000;
        uint256 payout = p.price - burnAmt;

        clawd.safeTransfer(DEAD, burnAmt);
        clawd.safeTransfer(p.merchant, payout);
        totalBurned += burnAmt;
        totalPayments++;
        subs[user][planId].lastPaid = block.timestamp;

        emit PaymentMade(planId, user, payout, burnAmt);
    }
}
