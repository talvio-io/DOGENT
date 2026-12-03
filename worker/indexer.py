#!/usr/bin/env python3
"""DOGENT kennel worker: scans contract events and rebuilds the public
record files (board.json, track.json, status.json, dogtag.json).
State (checkpoint + aggregates) lives in worker/state.json next to this file."""
import json, os, subprocess, sys, time
from datetime import datetime, timezone

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
STATE = os.path.join(HERE, 'state.json')
ENGINE = '0xC61e0eDa803122ea4337E2031132db7aAc74E2aa'
NFT = '0xA8b76BC05c40669aCEB83D5e3FA89643DadAa226'
ENDPOINTS = ['https://bsc-dataseed.binance.org', 'https://bsc-dataseed1.binance.org',
             'https://bsc-dataseed.bnbchain.org', 'https://bsc.publicnode.com', 'https://1rpc.io/bnb']
TOPICS = {
    '0xa8637f389ea4bf747cb5f69479b1655cc2cec0b272d1e8f4fa9bc67d4d3e5c4a': 'Minted',
    '0x57e47c4b83985bf2ebb4b02f3e868a301a1602847fab34e07a01cdc2e67ef760': 'BonusShards',
    '0xad19acbfe329ed02112851f095801de1e5474be0e6fcb5810aaf795fb120249f': 'InviterBound',
    '0x36a39cf3f9b8206db312650e7d954482535a2e33fb0b54e1030f149ed213823a': 'Swapped',
    '0xc2e80e3bacf33ef365410a88d9cd687270a047dd15b8962f3692f69ef5490468': 'TagMinted',
}
ep_idx = 0

def rpc(payload, tries=5):
    global ep_idx
    last = None
    for _ in range(tries):
        url = ENDPOINTS[ep_idx % len(ENDPOINTS)]
        try:
            out = subprocess.run(['curl', '-s', '-X', 'POST', url, '-H', 'Content-Type: application/json',
                                  '-d', json.dumps(payload), '--max-time', '25'], capture_output=True, text=True).stdout
            d = json.loads(out)
            if d.get('error'):
                last = d['error'].get('message', 'rpc error')
                ep_idx += 1
                time.sleep(1.2)
                continue
            return d['result']
        except Exception as e:
            last = str(e)
            ep_idx += 1
            time.sleep(1.2)
    raise RuntimeError('RPC failed: %s' % last)

def call(to, data):
    return rpc({"jsonrpc": "2.0", "id": 1, "method": "eth_call", "params": [{"to": to, "data": data}, "latest"]})

LOG_ENDPOINTS = ['https://bsc.publicnode.com', 'https://bsc-dataseed.bnbchain.org', 'https://bsc-dataseed1.binance.org']
log_idx = 0

def get_logs(address, frm, to):
    global log_idx
    payload = {"jsonrpc": "2.0", "id": 1, "method": "eth_getLogs",
               "params": [{"address": address, "topics": [[t for t in TOPICS]], "fromBlock": hex(frm), "toBlock": hex(to)}]}
    last = None
    for attempt in range(14):
        url = LOG_ENDPOINTS[log_idx % len(LOG_ENDPOINTS)]
        try:
            out = subprocess.run(['curl', '-s', '-X', 'POST', url, '-H', 'Content-Type: application/json',
                                  '-d', json.dumps(payload), '--max-time', '25'], capture_output=True, text=True).stdout
            d = json.loads(out)
            if d.get('error'):
                last = d['error'].get('message', 'rpc error')
                if 'rate' in last.lower() or 'limit' in last.lower():
                    time.sleep(15)
                else:
                    log_idx += 1
                    time.sleep(3)
                continue
            return d['result']
        except Exception as e:
            last = str(e)
            log_idx += 1
            time.sleep(2.5)
    raise RuntimeError('getLogs failed: %s' % last)

def block_ts(n):
    b = rpc({"jsonrpc": "2.0", "id": 1, "method": "eth_getBlockByNumber", "params": [hex(n), False]})
    return int(b['timestamp'], 16)

def addr(topic):
    return '0x' + topic[-40:]

def words(data):
    d = data[2:]
    return [int(d[i:i + 64], 16) for i in range(0, len(d) - 63, 64)]

def main():
    st = {'lastBlock': 0, 'cycles': {}, 'holders': {}, 'inviters': {}, 'minted': 0, 'swapped': 0, 'tags': 0}
    if os.path.exists(STATE):
        st = json.load(open(STATE))
    latest = int(rpc({"jsonrpc": "2.0", "id": 1, "method": "eth_blockNumber", "params": []}), 16)
    start = st['lastBlock'] + 1 if st['lastBlock'] else latest - 8200
    if start > latest:
        print('already up to date at block', latest)
    frm = start
    chunks_left = 4
    while frm <= latest and chunks_left > 0:
        chunks_left -= 1
        to = min(frm + 999, latest)
        for contract in (ENGINE, NFT):
            logs = get_logs(contract, frm, to) or []
            for lg in logs:
                kind = TOPICS.get(lg['topics'][0].lower())
                if not kind:
                    continue
                w = words(lg['data'])
                if kind == 'Minted':
                    wallet, cyc, qty = addr(lg['topics'][1]), int(lg['topics'][2], 16), w[0]
                    c = st['cycles'].setdefault(str(cyc), {'minted': 0, 'claimed': 0})
                    c['minted'] += qty
                    h = st['holders'].setdefault(wallet, {'shards': 0, 'sinceCycle': cyc})
                    h['shards'] += qty
                    h['sinceCycle'] = min(h['sinceCycle'], cyc)
                    st['minted'] += qty
                elif kind == 'BonusShards':
                    inviter, qty = addr(lg['topics'][1]), w[0]
                    h = st['holders'].setdefault(inviter, {'shards': 0, 'sinceCycle': int(lg['topics'][2], 16) if len(lg['topics']) > 2 else 0})
                    h['shards'] += qty
                    iv = st['inviters'].setdefault(inviter, {'invites': 0, 'earned': 0})
                    iv['earned'] += qty
                elif kind == 'InviterBound':
                    inviter = addr(lg['topics'][2])
                    iv = st['inviters'].setdefault(inviter, {'invites': 0, 'earned': 0})
                    iv['invites'] += 1
                elif kind == 'Swapped':
                    wallet, shards = addr(lg['topics'][1]), w[0]
                    h = st['holders'].setdefault(wallet, {'shards': 0, 'sinceCycle': 0})
                    h['shards'] -= shards
                    cyc = block_ts(int(lg['blockNumber'], 16)) // 1200
                    c = st['cycles'].setdefault(str(cyc), {'minted': 0, 'claimed': 0})
                    c['claimed'] += shards
                    st['swapped'] += shards
                elif kind == 'TagMinted':
                    st['tags'] = w[1]
            time.sleep(1.5)
        st['lastBlock'] = to
        json.dump(st, open(STATE, 'w'), indent=1)
        print('chunk done to block', to, '| minted so far', st['minted'], flush=True)
        frm = to + 1
    # cross-check against the contracts
    chain_minted = int(call(ENGINE, '0xa2309ff8'), 16)
    chain_swapped = int(call(ENGINE, '0xd8501f4f'), 16)
    chain_tags = int(call(NFT, '0x02c7e7af'), 16)
    warn = []
    if chain_minted != st['minted']: warn.append('minted state %d vs chain %d' % (st['minted'], chain_minted))
    if chain_swapped != st['swapped']: warn.append('swapped state %d vs chain %d' % (st['swapped'], chain_swapped))
    if chain_tags != st['tags']: warn.append('tags state %d vs chain %d' % (st['tags'], chain_tags))
    today = datetime.now(timezone.utc).strftime('%Y-%m-%d')
    complete = (st['lastBlock'] >= latest - 2) and not warn
    inviters = [{'id': a, 'invites': v['invites'], 'earned': v['earned']} for a, v in st['inviters'].items() if v['invites'] > 0 or v['earned'] > 0]
    inviters.sort(key=lambda r: (-r['invites'], -r['earned']))
    holders = [{'wallet': a, 'shards': v['shards'], 'sinceCycle': v['sinceCycle']} for a, v in st['holders'].items() if v['shards'] > 0]
    holders.sort(key=lambda r: -r['shards'])
    if complete:
        json.dump({'updated': today, 'inviters': inviters[:10], 'holders': holders[:10]}, open(os.path.join(ROOT, 'board.json'), 'w'), indent=2)
        cycles = [{'cycle': int(c), 'minted': v['minted'], 'claimed': v['claimed']} for c, v in sorted(st['cycles'].items(), key=lambda kv: int(kv[0])) if v['minted'] > 0 or v['claimed'] > 0]
        json.dump({'updated': today, 'cycles': cycles}, open(os.path.join(ROOT, 'track.json'), 'w'), indent=2)
        print('board.json + track.json published')
    else:
        print('scan incomplete or totals mismatch — board/track held back this run')
    json.dump({'updated': today, 'mintOpen': True, 'shardsMinted': chain_minted, 'dogentClaimed': chain_swapped * 10000}, open(os.path.join(ROOT, 'status.json'), 'w'), indent=2)
    json.dump({'minted': chain_tags, 'updated': today}, open(os.path.join(ROOT, 'dogtag.json'), 'w'), indent=2)
    json.dump(st, open(STATE, 'w'), indent=1)
    print('scanned to block', st['lastBlock'], '| minted', st['minted'], '| swapped', st['swapped'], '| tags', st['tags'],
          '| holders', len(holders), '| inviters', len(inviters), '| cycles', len(cycles))
    if warn: print('WARNINGS:', '; '.join(warn))

if __name__ == '__main__':
    main()
