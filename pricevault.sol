// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// Chainlink price feed interface
// This import gives our contract a "blueprint" of the Chainlink oracle.
// An interface only declares what functions exist.
import "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

// This import brings in a battle-tested access control system,
// instead of writing our own "only owner" logic.
// It handles: tracking the owner, restricting functions, transferring ownership.
import "@openzeppelin/contracts/access/Ownable.sol";

// Reentrancy protection for any function that sends ETH to an
// address the contract doesn't control (e.g. a user's own wallet
// or a malicious contract impersonating a user).
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract PriceVault is Ownable, ReentrancyGuard {
    // type: AggregatorV3Interface (a contract interface, like a remote control)
    // visibility: "public" means anyone can read the oracle address
    // purpose: stores the address of the Chainlink ETH/USD price feed contract
    AggregatorV3Interface public priceFeed;

    // deposits: tracks how much each user has deposited
    // key: Ethereum address
    // value: amount of ETH deposited, in wei (1 ETH = 10^18 wei)
    mapping(address => uint256) public deposits;

    // sum of all ETH currently held in the vault on behalf of users
    uint256 public totalDeposited;

    // minimum deposit threshold, expressed in USD with 8 decimals
    // (matches Chainlink's ETH/USD feed decimals)
    uint256 public minimumDepositUSD;

    // maximum age (in seconds) a Chainlink price update is allowed to be
    // before we consider it stale and refuse to use it.
    // 1 hour is a reasonable default for the ETH/USD mainnet feed
    // (which has a ~1h heartbeat); tighten or loosen for your feed.
    uint256 public maxPriceAge = 1 hours;

    // fires whenever a user deposits ETH
    // "user" indexed so a frontend can filter/search by address
    event Deposited(address indexed user, uint256 amount, uint256 usdValue);

    // fires whenever a user withdraws their own ETH
    event UserWithdrawn(address indexed user, uint256 amount, uint256 usdValue);

    // fires whenever the owner withdraws ETH (e.g. protocol fees, if you add them)
    event OwnerWithdrawn(address indexed owner, uint256 amount, uint256 usdValue);

    // fires whenever the admin changes the minimum deposit
    event MinimumDepositUpdated(uint256 oldMinimum, uint256 newMinimum);

    // fires whenever the admin changes the max allowed price age
    event MaxPriceAgeUpdated(uint256 oldMaxAge, uint256 newMaxAge);

    // constructor: runs once, when the contract is deployed
    // _priceFeed: the Ethereum address of the Chainlink price feed contract
    constructor(address _priceFeed) Ownable(msg.sender) {
        priceFeed = AggregatorV3Interface(_priceFeed);
        // cast the address to the interface so we can call functions like
        // latestRoundData() on it. If the address is wrong, calls will revert.

        minimumDepositUSD = 10 * 10 ** 8; // $10.00 (8 decimals)
    }

    // modifier: ensures the ETH being sent is worth at least minimumDepositUSD
    modifier minimumDeposit() {
        uint256 usdValue = getDepositValue(msg.value);
        require(usdValue >= minimumDepositUSD, "deposit below minimum");
        _;
    }

    // ---- deposit ----

    function deposit() public payable minimumDeposit {
        deposits[msg.sender] += msg.value;
        totalDeposited += msg.value;

        uint256 usdValue = getDepositValue(msg.value);
        emit Deposited(msg.sender, msg.value, usdValue);
    }

    // ---- withdrawals ----

    // BUG FIX #1 + #2:
    // Original contract had no way for a user to withdraw their own funds -
    // `withdraw()` was `onlyOwner`, so deposited ETH was permanently under
    // the owner's control. This function gives users their money back.
    //
    // It also fixes the accounting bug: `deposits[msg.sender]` is now
    // decremented on withdrawal. In the original, this mapping only ever
    // increased, so balances would have drifted from reality the moment
    // any withdrawal logic touched them.
    //
    // `nonReentrant` + checks-effects-interactions (state updated BEFORE
    // the external call) protects against reentrancy: a malicious
    // contract calling this function can't re-enter and drain more than
    // it's owed before its balance is zeroed out.
    function userWithdraw(uint256 _amount) public nonReentrant {
        require(_amount > 0, "amount must be greater than zero");
        require(deposits[msg.sender] >= _amount, "insufficient balance");

        // effects before interactions
        deposits[msg.sender] -= _amount;
        totalDeposited -= _amount;

        uint256 usdValue = getDepositValue(_amount);

        (bool success, ) = payable(msg.sender).call{value: _amount}("");
        require(success, "transfer failed");

        emit UserWithdrawn(msg.sender, _amount, usdValue);
    }

    // Owner withdrawal is kept separate from user funds. It can now only
    // pull ETH that isn't owed to any depositor (e.g. leftover balance from
    // direct transfers, or protocol fees if you add them later) - it can
    // no longer touch `totalDeposited`, which belongs to depositors.
    function ownerWithdraw(uint256 _amount) public onlyOwner nonReentrant {
        uint256 withdrawable = address(this).balance - totalDeposited;
        require(_amount <= withdrawable, "cannot withdraw user funds");

        uint256 usdValue = getDepositValue(_amount);

        (bool success, ) = payable(owner()).call{value: _amount}("");
        require(success, "transfer failed");

        emit OwnerWithdrawn(owner(), _amount, usdValue);
    }

    // ---- price vault functions ----

    // BUG FIX #3:
    // Original only checked `timeStamp > 0`, which just proves the round
    // was answered at SOME point in the feed's history - not that the
    // answer is recent. If the feed stalls, this would silently keep
    // returning a stale price forever. Now checks the update is within
    // `maxPriceAge` seconds, and that the round wasn't left incomplete.
    function getLatestPrice() public view returns (int256) {
        (
            uint80 roundID,
            int256 price,
            /* uint256 startedAt */,
            uint256 timeStamp,
            uint80 answeredInRound
        ) = priceFeed.latestRoundData();

        require(price > 0, "invalid price");
        require(timeStamp > 0, "round data not complete");
        require(block.timestamp - timeStamp <= maxPriceAge, "stale price");
        require(answeredInRound >= roundID, "stale round");

        return price;
    }

    function getDepositValue(uint256 _ethAmount) public view returns (uint256) {
        int256 price = getLatestPrice();
        uint256 ethPrice = uint256(price);
        uint256 usdValue = (_ethAmount * ethPrice) / 10 ** 18;
        return usdValue;
    }

    function getUserDepositValue(address _user) public view returns (uint256) {
        return getDepositValue(deposits[_user]);
    }

    function getTotalValue() public view returns (uint256) {
        return getDepositValue(totalDeposited);
    }

    // ---- view functions ----

    function getUserDeposit(address _user) public view returns (uint256) {
        return deposits[_user];
    }

    function getContractBalance() public view returns (uint256) {
        return address(this).balance;
    }

    // ---- admin functions ----

    // BUG FIX #5: now emits an event so off-chain monitoring/audits can
    // track when this critical parameter changes.
    function setMinimumDeposit(uint256 _newMinimum) public onlyOwner {
        uint256 old = minimumDepositUSD;
        minimumDepositUSD = _newMinimum;
        emit MinimumDepositUpdated(old, _newMinimum);
    }

    function setMaxPriceAge(uint256 _newMaxAge) public onlyOwner {
        require(_newMaxAge > 0, "max age must be greater than zero");
        uint256 old = maxPriceAge;
        maxPriceAge = _newMaxAge;
        emit MaxPriceAgeUpdated(old, _newMaxAge);
    }

    // ---- receive function ----

    receive() external payable {
        deposit();
    }
}
