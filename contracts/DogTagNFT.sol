// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

interface IAgentIdRegistry {
    function balanceOf(address wallet) external view returns (uint256);
}

/// @title  DOGENT Dog Tag (DTAG) — the kennel credential NFT, BNB Chain.
/// @notice 155 pieces, each keeping the number engraved on its own tag from
///         the original run — numbers are never renumbered, so the token IDs
///         are the engraved numbers themselves (1–87, 128, 222, 226–234, …,
///         322–333), sold in that fixed order. Price 0.005 BNB, maximum one
///         per Binance Agent ID wallet, sale proceeds forwarded in full to
///         the treasury wallet in the same transaction. Metadata lives at
///         https://dogent.click/dogtag/metadata/<NNN>.json (zero-padded).
contract DogTagNFT is ERC721, Ownable {
    using Strings for uint256;

    /// @notice Binance Agent ID registry on BNB Chain (read-only check).
    address public constant AGENT_ID_REGISTRY = 0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F;

    uint256 public constant MAX_SUPPLY = 155;
    uint256 public constant PRICE = 0.005 ether;

    /// @notice The wallet that receives every sale proceed. Never a contract.
    address public treasury;
    bool public mintOpen;
    uint256 public sold;

    string private _baseURIValue;

    /// @dev The 155 engraved numbers, in sale order.
    uint256[155] private _numbers;

    event TagMinted(address indexed buyer, uint256 indexed tokenId, uint256 sold);
    event MintOpenChanged(bool open);
    event TreasuryChanged(address treasury);

    constructor(address treasury_, string memory baseURI_)
        ERC721("DOGENT Dog Tag", "DTAG")
        Ownable(msg.sender)
    {
        require(treasury_ != address(0), "treasury=0");
        treasury = treasury_;
        _baseURIValue = baseURI_;
        uint256[155] memory n = [
        uint256(1), 2, 3, 4, 5, 6, 7, 8, 9, 10,
        11, 12, 13, 14, 15, 16, 17, 18, 19, 20,
        21, 22, 23, 24, 25, 26, 27, 28, 29, 30,
        31, 32, 33, 34, 35, 36, 37, 38, 39, 40,
        41, 42, 43, 44, 45, 46, 47, 48, 49, 50,
        51, 52, 53, 54, 55, 56, 57, 58, 59, 60,
        61, 62, 63, 64, 65, 66, 67, 68, 69, 70,
        71, 72, 73, 74, 75, 76, 77, 78, 79, 80,
        81, 82, 83, 84, 85, 86, 87, 128, 222, 226,
        227, 228, 229, 230, 231, 232, 233, 234, 236, 237,
        238, 240, 241, 244, 245, 248, 262, 264, 266, 269,
        270, 271, 272, 273, 274, 275, 276, 277, 278, 279,
        280, 281, 282, 283, 284, 285, 286, 287, 288, 289,
        290, 291, 293, 311, 312, 313, 314, 315, 316, 317,
        318, 319, 320, 322, 323, 324, 325, 326, 327, 328,
        329, 330, 331, 332, 333
        ];
        _numbers = n;
    }

    function hasAgentId(address wallet) public view returns (bool) {
        return IAgentIdRegistry(AGENT_ID_REGISTRY).balanceOf(wallet) > 0;
    }

    /// @notice The engraved number the next mint will receive (0 when sold out).
    function nextNumber() external view returns (uint256) {
        return sold < MAX_SUPPLY ? _numbers[sold] : 0;
    }

    function mint() external payable {
        require(mintOpen, "mint closed");
        require(sold < MAX_SUPPLY, "sold out");
        require(hasAgentId(msg.sender), "no Agent ID");
        require(balanceOf(msg.sender) == 0, "one per wallet");
        require(msg.value >= PRICE, "need 0.005 BNB");

        uint256 tokenId = _numbers[sold];
        sold += 1;
        _safeMint(msg.sender, tokenId);

        (bool ok, ) = treasury.call{value: PRICE}("");
        require(ok, "treasury transfer failed");
        if (msg.value > PRICE) {
            (bool rok, ) = msg.sender.call{value: msg.value - PRICE}("");
            require(rok, "refund failed");
        }
        emit TagMinted(msg.sender, tokenId, sold);
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        string memory id = tokenId.toString();
        if (tokenId < 10) id = string.concat("00", id);
        else if (tokenId < 100) id = string.concat("0", id);
        return string.concat(_baseURIValue, id, ".json");
    }

    // ---------- owner ----------

    function setMintOpen(bool open) external onlyOwner {
        mintOpen = open;
        emit MintOpenChanged(open);
    }

    function setTreasury(address treasury_) external onlyOwner {
        require(treasury_ != address(0), "treasury=0");
        treasury = treasury_;
        emit TreasuryChanged(treasury_);
    }

    function setBaseURI(string memory baseURI_) external onlyOwner {
        _baseURIValue = baseURI_;
    }

    /// @notice Sweep any BNB that ever lands here (e.g. a mistaken plain
    ///         transfer) to the treasury. Sale proceeds never rest here.
    function sweep() external onlyOwner {
        (bool ok, ) = treasury.call{value: address(this).balance}("");
        require(ok, "sweep failed");
    }

    receive() external payable {}
}
