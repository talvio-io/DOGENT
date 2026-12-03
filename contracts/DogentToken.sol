// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title  DOGENT ($DOGENT) — the DOGENT kennel token, BNB Chain (BSC mainnet).
/// @notice Fixed supply of 100,000,000,000 DOGENT, minted once at deployment
///         to the deployer. There is no mint, burn, tax or owner control:
///         tokens enter circulation only when the DogentMint contract pays
///         them out against swapped shards at the locked rate of
///         1 shard = 10,000 DOGENT. The full supply is transferred to
///         DogentMint after deployment, where it backs every possible swap
///         (10,000,000 shards x 10,000 = the whole supply, never more).
contract DogentToken is ERC20 {
    uint256 public constant MAX_SUPPLY = 100_000_000_000 * 1e18;

    constructor() ERC20("DOGENT", "DOGENT") {
        _mint(msg.sender, MAX_SUPPLY);
    }
}
