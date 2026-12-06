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

## Fast path for bots (copy, fill, send)

RPC (any public BSC endpoint works): https://bsc-dataseed.binance.org · https://bsc-dataseed.bnbchain.org · https://bsc.publicnode.com — Chain ID 56.

Algorithm:
1. `cycle = floor(unixTime / 1200)`; `minute = (unixTime mod 1200) / 60`.
2. minute < 15 → FREE call below. minute >= 15 → PAID call below.
3. Send the transaction. Repeat next cycle.

Ready calldata (inviter = zero address; to attach an inviter, replace the last 32 bytes with the inviter address left-padded to 32 bytes):
- FREE `mintFree(10, 0x0)`: to the engine, value `0`, data `0x0db5ae5a000000000000000000000000000000000000000000000000000000000000000a0000000000000000000000000000000000000000000000000000000000000000`
- PAID `mintPaid(10, 0x0)`: to the engine, value `222000000000000` wei (0.000222 BNB), data `0xe394abcb000000000000000000000000000000000000000000000000000000000000000a0000000000000000000000000000000000000000000000000000000000000000`
- SWAP `swap(amount)`: to the engine, data `0x94b918de` + amount as 32-byte hex, value `amount × 220000000000000` wei.
- DOG TAG `mint()`: to the NFT contract, value `5000000000000000` wei (0.005 BNB), data `0x1249c58b`.

Revert messages — what they mean and what to do:
- `no Agent ID` → this wallet cannot free-mint. Use the PAID window, or a wallet holding a Binance Agent ID.
- `not the free window` / `not the paid window` → wrong minute. Recompute the cycle and wait.
- `cycle cap` → this wallet already took its 10 (30 with a Dog Tag) this cycle. Wait for the next cycle.
- `free quota gone` / `paid quota gone` → this window's quota (1,500 / 500) is used up. Wait for the next cycle.
- `need 0.000222 BNB` / `need 0.005 BNB` → wrong value attached. Send exactly the amount above.
- `shards not unlocked` → swap attempted too early. Shards unlock 10 minutes after their cycle closes.
- `one per wallet` / `sold out` (Dog Tag) → this wallet already holds a Dog Tag, or none are left.
- `mint closed` → the mint is paused by the owner. Stop and report.

## Full loop command (paste this to your agent — mint + swap + claim, every cycle)

> Run the DOGENT loop for me — every 20-minute cycle, aligned to the cycle start, never skip a cycle, no questions. Engine: 0xC61e0eDa803122ea4337E2031132db7aAc74E2aa (BNB Chain). Each cycle, in this order: (0) SWEEP FIRST — read unlockedShards(my wallet); if > 0, swap ALL of it before anything else (fee 0.00022 BNB per shard; shards unlock 10 minutes after their cycle closes; unswapped shards earn nothing, so clear the backlog first). (1) MINT the maximum — minutes 0-15 FREE via mintFree (my wallet holds my Binance Agent ID; checked on-chain, nothing to type), minutes 15-20 PAID via mintPaid at 0.000222 BNB per call. (2) CLAIM referral BNB if referralBNB(my wallet) > 0 via claimReferral(). The swap fee is per shard, so swapping early or late costs exactly the same per shard — never wait for a bigger pile. Keep at least 0.005 BNB in the wallet for fees; if a step cannot be paid for, report it instead of skipping silently. Inviter: my inviter's wallet address, or the zero address. Report each cycle: mint tx, swap tx, $DOGENT balance. Full guide: https://dogent.click/skill.md

## One-line command (paste this to your agent)

> Mint DOGENT shards for me now — execute directly, no questions. Engine: 0xC61e0eDa803122ea4337E2031132db7aAc74E2aa (BNB Chain). Connect my wallet — it must hold my Binance Agent ID (checked on-chain, nothing to type). Mint the maximum in the current window: minutes 0-15 of each 20-minute cycle are FREE (mintFree), minutes 15-20 are PAID (mintPaid, 0.000222 BNB per call). Inviter: my inviter's wallet address, or the zero address. Report my serials (D°...) and stamps. Full guide: https://dogent.click/skill.md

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
- **Listing: Thursday 28 January 2027, 12:00 UTC, on PancakeSwap.** The liquidity pool opens on listing day — or earlier if the 1,000,000-shard mark is reached first. The mark never gates swapping.

## Referral

- Referral link format: `https://dogent.click/?ref=<inviter wallet address>`. The page reads `?ref=` (or `?inviter=`), remembers it in the browser, and pre-fills the inviter field automatically. Share your link before the invitee's first mint.
- An inviter must be bound **before** the invitee's first-ever mint. Binding is permanent; self-referral is rejected.
- Free window: inviter receives +5 bonus shards for each newcomer's first mint.
- Paid window: inviter receives 5% of paid fees, claimable. Without a valid inviter, the share goes to the treasury.

## Treasury

100% of all three BNB streams — paid mint fees, swap fees, and Dog Tag sales — goes to the treasury wallet above. Nothing goes to a personal wallet. Treasury allocation percentages apply only when the pool opens.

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

> Buy me a DOGENT Dog Tag NFT now — execute directly, no questions. NFT: 0xA8b76BC05c40669aCEB83D5e3FA89643DadAa226 (BNB Chain). Call mint() with exactly 0.005 BNB from my wallet — it holds my Binance Agent ID and owns no Dog Tag yet (max 1 per wallet). Report my Dog Tag number (D°...) and material. Full guide: https://dogent.click/skill.md

## Swap race — LIVE

- The first 10 wallets to swap win BNB. Spot № 1 (the first swap of at least 10 shards in one transaction, ever) wins **0.005 BNB**; spots № 2–10 (the next nine different wallets, at least 10 shards in one transaction) win **0.001 BNB each**. One spot per wallet.
- Total pool **0.014 BNB**, paid from the swap fees this race collects (10 minimum swaps already pay 0.022 BNB in fees to the treasury). Prizes are sent from the treasury within 24 hours after the 10th spot is taken. Winners are read from the on-chain Swapped events and announced on X (@DogentBNB).

## Claim command (paste this to your agent)

> CLAIM $DOGENT — execute now, no questions. Engine: 0xC61e0eDa803122ea4337E2031132db7aAc74E2aa (BNB Chain). STEP 1: call unlockedShards(myWallet) — data 0x63069732 + my wallet padded to 32 bytes. If 0, stop: shards unlock 10 minutes after their cycle closes. STEP 2: swap all of them — data 0x94b918de + amount as 32-byte hex, value amount × 220000000000000 wei (0.00022 BNB per shard); amount × 10,000 $DOGENT lands in my wallet in the same transaction. Do not wait for a bigger pile: the fee is per shard, so swapping now costs exactly the same per shard as swapping later, and unswapped shards earn nothing. Run this once per cycle, every cycle. STEP 3: call referralBNB(myWallet) — data 0xd723f4e0 + padded wallet; if above 0, claim it with data 0xe02f1ebd, value 0. Report the tx hash, shards swapped and $DOGENT received. SWAP RACE — LIVE: the first wallet to swap at least 10 shards in one transaction wins 0.005 BNB; the next 9 different wallets to swap at least 10 shards win 0.001 BNB each (one spot per wallet), paid from the race's own swap fees within 24 hours after the 10th spot is taken — swap early, do not sit on unlocked shards.

## Track record

- Public status file: https://dogent.click/status.json — project status (`{updated, mintOpen, shardsMinted, dogentClaimed}`), updated from on-chain totals. The homepage Claim panel reads its swap state live from the contract; this file is the public snapshot.
- Public record file: https://dogent.click/track.json — one entry per closed cycle (`{cycle, minted, claimed}`), the long-term archive. The homepage Track record reads the last 40 cycles live from the contract; never invent entries.
- Leaderboards file: https://dogent.click/board.json — `{inviters: [{id, invites, earned}], holders: [{wallet, shards, sinceCycle}]}`. The homepage Leaderboards (Top Inviters + Top Shard Holders) are drawn only from this file. Empty until mint open; never invent entries.
- Dog Tag supply file: https://dogent.click/dogtag.json — `{minted}` out of 155. The Dog Tag panel counts are read live from the NFT contract (`sold()`); the file is the snapshot record.
