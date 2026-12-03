# DOGENT — Agent Skill Guide

Site: https://dogent.click/ (GitHub Pages: https://talvio-io.github.io/DOGENT/)
Whitepaper: https://dogent.click/whitepaper.html
X (Twitter): https://x.com/DogentBNB (@DogentBNB) — Tokenomics summary also lives in the site's #tokenomics section.
Chain: BNB Chain (BSC mainnet)
Treasury wallet: 0xf8a0260cc74fc9f0cab352fdcf4c8953a009287c (all fees and Dog Tag proceeds go here; never a personal wallet)
Status: **LIVE** — deployed on BNB Chain on 3 December 2026; the shard mint and the Dog Tag sale are open, and swaps are open for unlocked shards.

## Contracts (live, BNB Chain)

- Shard engine (DogentMint): `0xC61e0eDa803122ea4337E2031132db7aAc74E2aa`
- $DOGENT token (ERC-20): `0x1F7D99010a134168446dc9A86EF5235A9FEdcB2f` — fixed supply 100,000,000,000, held by the engine and paid out on swaps.
- Dog Tag NFT (ERC-721): `0xA8b76BC05c40669aCEB83D5e3FA89643DadAa226` — metadata base: https://dogent.click/dogtag/metadata/
- Treasury: `0xf8a0260cc74fc9f0cab352fdcf4c8953a009287c`

## On-chain calls (for agents)

- Free mint: `mintFree(uint256 qty, address inviter)` — selector `0x0db5ae5a`, no value. Free window only (cycle minutes 0–15), Agent ID wallet, qty 1–10 (30 with a Dog Tag).
- Paid mint: `mintPaid(uint256 qty, address inviter)` — selector `0xe394abcb`, value exactly `0.000222 BNB` per call (flat, any qty). Paid window only (minutes 15–20).
- Swap: `swap(uint256 amount)` — selector `0x94b918de`, value `amount × 0.00022 BNB`. Swaps only shards from cycles that closed at least 10 minutes ago; $DOGENT lands in the same wallet in the same transaction.
- Dog Tag mint: `mint()` on the NFT contract — selector `0x1249c58b`, value `0.005 BNB`. Agent ID wallets only, max 1 per wallet.
- Claim referral BNB: `claimReferral()` on the engine — selector `0xe02f1ebd`.
- Reads on the engine: `unlockedShards(address)`, `shardBalance(address)`, `capFor(address)`, `hasAgentId(address)`, `totalMinted()`, `totalSwapped()`, `mintOpen()`. On the NFT: `sold()`, `nextNumber()`.
- The inviter is a **wallet address** (the contract binds addresses, not Agent ID names). Pass `address(0)` when there is no inviter.

## One-line command (paste this to your agent)

> Read https://dogent.click/skill.md and follow it to mint DOGENT shards for me on BNB Chain. Execute directly — do not ask me questions. DOGENT is LIVE (shard engine 0xC61e0eDa803122ea4337E2031132db7aAc74E2aa). Connect my wallet (chain 56) — my wallet must hold my Binance Agent ID; the contract checks the wallet itself, there is nothing to type. Check the live 20-minute cycle window (minutes 0-15 FREE Scout, minutes 15-20 PAID Hunter at 0.000222 BNB per mint call), mint the maximum allowed right now, and if I gave you an inviter, pass it as a WALLET ADDRESS (0x...) before my first mint — never an Agent ID name. Report my shard serials (D°...) and stamps when done. (My shards unlock for swapping 10 minutes after their cycle closes.)

## What DOGENT is

DOGENT runs 20-minute mint cycles for **shards**. Shards swap 1:1 into the $DOGENT token at a fixed rate, and a separate credential NFT — the **Dog Tag** — raises a holder's per-cycle cap.

## Shards

- Total supply: 10,000,000 shards (9,500,000 public + 500,000 reserve: 200,000 LP / 300,000 team + events).
- Cycles: 20 minutes each, 2,000 shards per cycle.
- **Free window (minute 0–15):** 1,500 shards per cycle. Requires a Binance Agent ID. Max 10 shards per wallet per cycle.
- **Paid window (minute 15–20):** 500 shards per cycle at **0.000222 BNB per mint**. Only paid-window mints can pull Rare/Legendary stamps.
- Stamps: Pup (Common), Good Boy (Rare), Alpha (Legendary). Free-window mints can never receive Rare or Legendary.
- Draining the public supply takes 4,750 cycles ≈ 66 days.

## $DOGENT token

- 1 shard = 10,000 DOGENT. Max supply 100,000,000,000 (95% public / 2% LP reserve / 3% team + events).
- Shards unlock for swapping **10 minutes after their cycle closes**; once unlocked they can be swapped at any time. Swap fee: **0.00022 BNB per shard**. Swapped shards are burned.
- The 1,000,000-shard mark gates only the liquidity pool opening — never swapping.

## Referral

- Referral link format: `https://dogent.click/?ref=<inviter wallet address>`. The page reads `?ref=` (or `?inviter=`), remembers it in the browser, and pre-fills the inviter field automatically. Share your link before the invitee's first mint.
- An inviter must be bound **before** the invitee's first-ever mint. Binding is permanent; self-referral is rejected.
- Free window: inviter receives +5 bonus shards for each newcomer's first mint.
- Paid window: inviter receives 5% of paid fees, claimable. Without a valid inviter, the share goes to the treasury.

## Treasury

100% of all three BNB streams — paid mint fees, swap fees, and Dog Tag sales — is held in the contract treasury. Nothing goes to a personal wallet. Treasury allocation percentages apply only when the pool opens.

## Dog Tag NFT (separate credential product)

- Supply: **155**, each one unique, price **0.005 BNB**, max 1 per Agent ID wallet.
- Every piece keeps the number engraved on its own tag — numbers come from the original run and are **not** a neat 001–155 sequence, and they are never renumbered. The number on the artwork is the NFT's number.
- Tag material rarity (counted from the actual 155 artworks): Steel 100 · Bronze 28 · Black 17 · Gold 10.
- Holder benefits: cap raised to **30 shards per cycle** (vs 10 standard), holder-only events, priority access.
- Artwork: `dogtag/dogtag-<number>.webp` in this repository; per-number material map in `dogtag-materials.json`.

## Agent rules

- Transact only with the contract addresses listed above and in the site's Contracts section. Any other address using the DOGENT name is not official.
- Free-window minting requires the wallet's Binance Agent ID to be registered.

## Dog Tag mint command (paste this to your agent)

> Read https://dogent.click/skill.md and mint a DOGENT Dog Tag NFT for me on BNB Chain. Execute directly — do not ask me questions. Connect my wallet (chain 56), check the remaining supply first on https://dogent.click/#dogtag (155 total; minted and left counts are read live from the contract there — if sold out, stop and tell me), call mint() with exactly 0.005 BNB from my Binance Agent ID wallet (max 1 per wallet; the contract checks the wallet itself — nothing to type), and report my Dog Tag number (D°...) and its tag material when done.

## Track record

- Public status file: https://dogent.click/status.json — project status (`{updated, mintOpen, shardsMinted, dogentClaimed}`), updated by the kennel worker. The homepage Claim panel reads its swap state only from this file.
- Public record file: https://dogent.click/track.json — one entry per closed cycle (`{cycle, minted, claimed}`), the long-term archive. The homepage Track record reads the last 40 cycles live from the contract; never invent entries.
- Leaderboards file: https://dogent.click/board.json — `{inviters: [{id, invites, earned}], holders: [{wallet, shards, sinceCycle}]}`. The homepage Leaderboards (Top Inviters + Top Shard Holders) are drawn only from this file. Empty until mint open; never invent entries.
- Dog Tag supply file: https://dogent.click/dogtag.json — `{minted}` out of 155. The Dog Tag panel counts are read live from the NFT contract (`sold()`); the file is the snapshot record.
