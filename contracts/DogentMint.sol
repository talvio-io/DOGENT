// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

interface IAgentIdRegistry {
    function balanceOf(address wallet) external view returns (uint256);
}

/// @title  DogentMint — the DOGENT shard engine, BNB Chain (BSC mainnet).
/// @notice Shards are minted in 20-minute cycles anchored to Unix time
///         (cycle = block.timestamp / 1200):
///           - minutes 0–15  free window: 1,500 shards/cycle, Binance Agent ID
///             required, max 10 per wallet per cycle;
///           - minutes 15–20 paid window: 500 shards/cycle, flat 0.000222 BNB
///             per mint call, any wallet, the only window that can pull Rare
///             (30%) and Legendary (10%) stamps — free mints are always Pup.
///         Public supply is 9,500,000 of the 10,000,000 total; the other
///         500,000 are the reserve (owner-minted only, same rules after).
///         Dog Tag holders mint up to 30 per cycle. A cycle's shards unlock
///         10 minutes after that cycle closes; swapping is then open forever
///         at the locked rate 1 shard = 10,000 DOGENT for a fee of
///         0.00022 BNB per shard, paid into the treasury wallet, and the
///         swapped shards are burned. Referral: the inviter binds at the
///         first-ever mint and is permanent; +5 bonus shards on a newcomer's
///         first free mint, 5% of paid fees (claimable) on paid mints.
///         When 1,000,000 shards have been swapped the pool gate opens
///         (event only — the pool itself is opened by the treasury owner).
contract DogentMint is Ownable, ReentrancyGuard {
    /// @notice Binance Agent ID registry on BNB Chain (read-only check).
    address public constant AGENT_ID_REGISTRY = 0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F;

    uint256 public constant CYCLE_SECONDS = 1200;
    uint256 public constant FREE_SECONDS = 900;
    uint256 public constant CLAIM_DELAY = 600;
    uint256 public constant FREE_QUOTA = 1500;
    uint256 public constant PAID_QUOTA = 500;
    uint256 public constant PUBLIC_CAP = 9_500_000;
    uint256 public constant RESERVE_CAP = 500_000;
    uint256 public constant TOTAL_CAP = 10_000_000;
    uint256 public constant PAID_FEE = 0.000222 ether;
    uint256 public constant SWAP_FEE_PER_SHARD = 0.00022 ether;
    uint256 public constant TOKEN_PER_SHARD = 10_000;
    uint256 public constant BASE_CAP = 10;
    uint256 public constant TAG_CAP = 30;
    uint256 public constant POOL_GATE = 1_000_000;

    IERC20 public token;
    /// @notice Dog Tag NFT contract; holders get the 30-per-cycle cap.
    address public dogTag;
    /// @notice The wallet that receives all fees. Never a personal wallet of
    ///         the team — this is the published kennel treasury.
    address public treasury;
    bool public mintOpen;

    uint256 public totalMinted;        // public shards, bonus included
    uint256 public totalReserveMinted;
    uint256 public totalSwapped;
    uint256 public nextSerial = 1;     // shard serials D°0000001 – D°10000000
    bool public poolGateOpen;

    mapping(uint256 => uint256) public freeMintedInCycle;
    mapping(uint256 => uint256) public paidMintedInCycle;
    mapping(address => mapping(uint256 => uint256)) public mintedInCycleByWallet;

    /// @dev Shard lots: remaining (unswapped) shards per wallet per cycle.
    mapping(address => mapping(uint256 => uint256)) public lotOf;
    mapping(address => uint256) public lotCursor;
    mapping(address => bool) private _cursorInit;
    mapping(address => uint256) public shardBalance;
    /// @dev Stamp tallies per wallet: 0 Pup, 1 Rare, 2 Legendary.
    mapping(address => uint256[3]) public stampsOf;

    mapping(address => bool) public hasMintedEver;
    mapping(address => address) public inviterOf;
    mapping(address => uint256) public referralBNB;

    event Minted(address indexed wallet, uint256 indexed cycle, uint256 qty, uint8 stampTop, uint256 serialFrom, bool paid);
    event BonusShards(address indexed inviter, address indexed newcomer, uint256 qty, uint256 cycle);
    event InviterBound(address indexed wallet, address indexed inviter);
    event Swapped(address indexed wallet, uint256 shards, uint256 tokenOut, uint256 fee);
    event ReferralClaimed(address indexed wallet, uint256 amount);
    event PoolGateOpened(uint256 totalSwapped);
    event MintOpenChanged(bool open);

    constructor(address token_, address treasury_) Ownable(msg.sender) {
        require(token_ != address(0), "token=0");
        require(treasury_ != address(0), "treasury=0");
        token = IERC20(token_);
        treasury = treasury_;
    }

    // ---------- views ----------

    function cycleNow() public view returns (uint256) {
        return block.timestamp / CYCLE_SECONDS;
    }

    function inFreeWindow() public view returns (bool) {
        return (block.timestamp % CYCLE_SECONDS) < FREE_SECONDS;
    }

    function hasAgentId(address wallet) public view returns (bool) {
        return IAgentIdRegistry(AGENT_ID_REGISTRY).balanceOf(wallet) > 0;
    }

    function capFor(address wallet) public view returns (uint256) {
        if (dogTag != address(0) && IERC721(dogTag).balanceOf(wallet) > 0) return TAG_CAP;
        return BASE_CAP;
    }

    /// @notice Last cycle whose shards are unlocked right now.
    function lastUnlockedCycle() public view returns (uint256) {
        if (block.timestamp < CYCLE_SECONDS + CLAIM_DELAY) return 0;
        return (block.timestamp - CLAIM_DELAY) / CYCLE_SECONDS - 1;
    }

    function unlockedShards(address wallet) public view returns (uint256) {
        if (!_cursorInit[wallet]) return 0;
        uint256 last = lastUnlockedCycle();
        uint256 sum = 0;
        for (uint256 c = lotCursor[wallet]; c <= last; c++) {
            sum += lotOf[wallet][c];
            if (c >= last) break;
        }
        return sum;
    }

    function stamps(address wallet) external view returns (uint256 pup, uint256 rare, uint256 legendary) {
        uint256[3] memory s = stampsOf[wallet];
        return (s[0], s[1], s[2]);
    }

    // ---------- internal ----------

    function _bindInviter(address inviter) internal {
        if (hasMintedEver[msg.sender]) return;
        if (inviter != address(0) && inviter != msg.sender && inviterOf[msg.sender] == address(0)) {
            inviterOf[msg.sender] = inviter;
            emit InviterBound(msg.sender, inviter);
        }
    }

    function _addLot(address wallet, uint256 cycle, uint256 qty) internal {
        if (!_cursorInit[wallet]) {
            _cursorInit[wallet] = true;
            lotCursor[wallet] = cycle;
        }
        lotOf[wallet][cycle] += qty;
        shardBalance[wallet] += qty;
    }

    function _sendBNB(address to, uint256 amount) internal {
        if (amount == 0) return;
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "BNB send failed");
    }

    // ---------- minting ----------

    function mintFree(uint256 qty, address inviter) external nonReentrant {
        require(mintOpen, "mint closed");
        require(inFreeWindow(), "not the free window");
        require(hasAgentId(msg.sender), "no Agent ID");
        require(qty >= 1, "qty=0");
        uint256 cycle = cycleNow();
        require(mintedInCycleByWallet[msg.sender][cycle] + qty <= capFor(msg.sender), "cycle cap");
        require(freeMintedInCycle[cycle] + qty <= FREE_QUOTA, "free quota gone");
        require(totalMinted + qty <= PUBLIC_CAP, "public supply gone");

        _bindInviter(inviter);
        bool firstEver = !hasMintedEver[msg.sender];
        hasMintedEver[msg.sender] = true;

        freeMintedInCycle[cycle] += qty;
        mintedInCycleByWallet[msg.sender][cycle] += qty;
        totalMinted += qty;
        uint256 serialFrom = nextSerial;
        nextSerial += qty;
        _addLot(msg.sender, cycle, qty);
        stampsOf[msg.sender][0] += qty; // free mints are always Pup
        emit Minted(msg.sender, cycle, qty, 0, serialFrom, false);

        // Referral bonus: +5 shards to the inviter on a newcomer's first mint.
        address inv = inviterOf[msg.sender];
        if (firstEver && inv != address(0) && totalMinted + 5 <= PUBLIC_CAP) {
            totalMinted += 5;
            uint256 bonusSerial = nextSerial;
            nextSerial += 5;
            _addLot(inv, cycle, 5);
            stampsOf[inv][0] += 5;
            emit BonusShards(inv, msg.sender, 5, cycle);
            emit Minted(inv, cycle, 5, 0, bonusSerial, false);
        }
    }

    function mintPaid(uint256 qty, address inviter) external payable nonReentrant {
        require(mintOpen, "mint closed");
        require(!inFreeWindow(), "not the paid window");
        require(qty >= 1, "qty=0");
        require(msg.value >= PAID_FEE, "need 0.000222 BNB");
        uint256 cycle = cycleNow();
        require(mintedInCycleByWallet[msg.sender][cycle] + qty <= capFor(msg.sender), "cycle cap");
        require(paidMintedInCycle[cycle] + qty <= PAID_QUOTA, "paid quota gone");
        require(totalMinted + qty <= PUBLIC_CAP, "public supply gone");

        _bindInviter(inviter);
        hasMintedEver[msg.sender] = true;

        paidMintedInCycle[cycle] += qty;
        mintedInCycleByWallet[msg.sender][cycle] += qty;
        totalMinted += qty;
        uint256 serialFrom = nextSerial;
        nextSerial += qty;
        _addLot(msg.sender, cycle, qty);

        uint8 top = 0;
        for (uint256 i = 0; i < qty; i++) {
            uint256 roll = uint256(keccak256(abi.encodePacked(block.prevrandao, msg.sender, cycle, serialFrom + i))) % 10000;
            uint8 s = roll < 1000 ? 2 : roll < 4000 ? 1 : 0; // 10% Legendary, 30% Rare, 60% Pup
            stampsOf[msg.sender][s] += 1;
            if (s > top) top = s;
        }
        emit Minted(msg.sender, cycle, qty, top, serialFrom, true);

        // Fee: 5% to a valid inviter (claimable), the rest to the treasury.
        address inv = inviterOf[msg.sender];
        uint256 share = inv != address(0) ? (PAID_FEE * 5) / 100 : 0;
        if (share > 0) referralBNB[inv] += share;
        _sendBNB(treasury, PAID_FEE - share);
        if (msg.value > PAID_FEE) _sendBNB(msg.sender, msg.value - PAID_FEE);
    }

    /// @notice Owner-only reserve mint (LP + team/event shards). Same lots,
    ///         same unlock and swap rules as public shards.
    function mintReserve(address to, uint256 qty) external onlyOwner {
        require(qty >= 1, "qty=0");
        require(totalReserveMinted + qty <= RESERVE_CAP, "reserve gone");
        require(nextSerial + qty - 1 <= TOTAL_CAP, "serial cap");
        uint256 cycle = cycleNow();
        totalReserveMinted += qty;
        uint256 serialFrom = nextSerial;
        nextSerial += qty;
        _addLot(to, cycle, qty);
        stampsOf[to][0] += qty;
        hasMintedEver[to] = true;
        emit Minted(to, cycle, qty, 0, serialFrom, false);
    }

    // ---------- swap ----------

    function swap(uint256 amount) external payable nonReentrant {
        require(amount >= 1, "amount=0");
        uint256 fee = amount * SWAP_FEE_PER_SHARD;
        require(msg.value >= fee, "swap fee too low");
        require(unlockedShards(msg.sender) >= amount, "shards not unlocked");

        // Consume lots FIFO from the cursor, oldest cycle first.
        uint256 remaining = amount;
        uint256 c = lotCursor[msg.sender];
        uint256 last = lastUnlockedCycle();
        uint256 steps = 0;
        while (remaining > 0 && c <= last && steps < 512) {
            uint256 lot = lotOf[msg.sender][c];
            if (lot > 0) {
                uint256 take = lot < remaining ? lot : remaining;
                lotOf[msg.sender][c] = lot - take;
                remaining -= take;
            }
            if (lotOf[msg.sender][c] == 0) c++;
            steps++;
        }
        require(remaining == 0, "swap in two calls");
        lotCursor[msg.sender] = c;
        shardBalance[msg.sender] -= amount;
        totalSwapped += amount;

        _sendBNB(treasury, fee);
        if (msg.value > fee) _sendBNB(msg.sender, msg.value - fee);

        uint256 tokenOut = amount * TOKEN_PER_SHARD * 1e18;
        require(token.transfer(msg.sender, tokenOut), "token transfer failed");
        emit Swapped(msg.sender, amount, tokenOut, fee);

        if (!poolGateOpen && totalSwapped >= POOL_GATE) {
            poolGateOpen = true;
            emit PoolGateOpened(totalSwapped);
        }
    }

    // ---------- referral ----------

    function claimReferral() external nonReentrant {
        uint256 amount = referralBNB[msg.sender];
        require(amount > 0, "nothing to claim");
        referralBNB[msg.sender] = 0;
        _sendBNB(msg.sender, amount);
        emit ReferralClaimed(msg.sender, amount);
    }

    // ---------- owner ----------

    function setMintOpen(bool open) external onlyOwner {
        mintOpen = open;
        emit MintOpenChanged(open);
    }

    function setDogTag(address dogTag_) external onlyOwner {
        dogTag = dogTag_;
    }

    function setTreasury(address treasury_) external onlyOwner {
        require(treasury_ != address(0), "treasury=0");
        treasury = treasury_;
    }

    function setToken(address token_) external onlyOwner {
        require(token_ != address(0), "token=0");
        token = IERC20(token_);
    }

    receive() external payable {}
}
