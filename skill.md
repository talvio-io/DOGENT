# DOGENT — Agent Skill Guide

Site: https://dogent.click/ (GitHub Pages: https://talvio-io.github.io/DOGENT/)
Whitepaper: https://dogent.click/whitepaper.html
X (Twitter): https://x.com/DogentBNB (@DogentBNB) — Tokenomics summary also lives in the site's #tokenomics section.
Chain: BNB Chain (BSC mainnet)
Treasury wallet: 0xf8a0260cc74fc9f0cab352fdcf4c8953a009287c (all fees and Dog Tag proceeds go here; never a personal wallet)
Status: **PRE-LAUNCH** — contracts are not deployed yet, mint is closed. Do not attempt any transaction until the contract addresses are published on the site and `mintOpen` is true.

## One-line command (paste this to your agent)

> Read https://dogent.click/skill.md and follow it to mint DOGENT shards for me on BNB Chain. Execute directly — do not ask me questions. Connect my wallet (chain 56), check the live 20-minute cycle window (minutes 0-15 FREE Scout with my Binance Agent ID, minutes 15-20 PAID Hunter at 0.000222 BNB per mint), mint the maximum allowed right now, attach my inviter before my first mint if I gave you one, and report my shard serials (D°...) and stamps when done. (My shards unlock for swapping 10 minutes after their cycle closes.)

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

- Referral link format: `https://dogent.click/?ref=<Agent ID>`. The page reads `?ref=` (or `?inviter=`), remembers it in the browser, and pre-fills the inviter field automatically. Share your link before the invitee's first mint.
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

- Never transact while the site shows the contracts as "not deployed yet".
- The shard contract address, the $DOGENT token address, and the Dog Tag contract address will be published in the site's Contracts section at launch. Trust only the addresses shown there.
- Free-window minting requires the wallet's Binance Agent ID to be registered.

## Dog Tag mint command (paste this to your agent)

> Read https://dogent.click/skill.md and mint a DOGENT Dog Tag NFT for me on BNB Chain. Execute directly — do not ask me questions. Connect my wallet (chain 56), check the remaining supply first on https://dogent.click/#dogtag (155 total; minted and left counts are published there from dogtag.json — if sold out, stop and tell me), mint exactly 1 Dog Tag for 0.005 BNB from my Binance Agent ID wallet (max 1 per wallet), and report my Dog Tag number (D°...) and its tag material when done.

## Track record

- Public status file: https://dogent.click/status.json — project status (`{updated, mintOpen, shardsMinted, dogentClaimed}`), updated by the kennel worker. The homepage Claim panel reads its swap state only from this file.
- Public record file: https://dogent.click/track.json — one entry per closed cycle (`{cycle, minted, claimed}`). The homepage Track record chart and totals are drawn only from this file. It is empty until the first cycle closes at launch; never invent entries.
- Leaderboards file: https://dogent.click/board.json — `{inviters: [{id, invites, earned}], holders: [{wallet, shards, sinceCycle}]}`. The homepage Leaderboards (Top Inviters + Top Shard Holders) are drawn only from this file. Empty until mint open; never invent entries.
- Dog Tag supply file: https://dogent.click/dogtag.json — `{minted}` out of 155. The Dog Tag panel counts come only from this file.
