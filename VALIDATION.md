# Repurposed Structures — validation evidence

Pin: Horizon `1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9`, horizon-mixins
`5a64af938ec86b00d53d16a408aabc0038fb3e57` (schema 6).
Jar: `repurposed_structures-7.5.22+1.21.1-neoforge.jar`, sha256
`64e64109acf7673b969aca9b3cca0bb555777cd7038aa16aa32a1548d753f257`.

## Ladder

| Step | Command | Result |
|---|---|---|
| carry is reproducible | `python3 tools/carry.py --check` | `carry --check: content/ matches the jar`, exit 0 |
| content is whole | `python3 tools/verify.py` | `PASS: every reference resolves and every shape is 26.3`, exit 0 |
| package builds | `cargo horizon-mod build` in `content/` (slot, `BUILD_LOCAL=1`) | `Built ./target/horizon-mod/repurposed_structures.hmod` |
| package is reproducible | rebuild, compare sha256 | `7391044b…` twice, 644,576 B |
| package checks | `cargo horizon-mod check repurposed_structures.hmod` | `no code: content only, nothing to run`, 0 failures |
| in-game proof | `env CTL=… GAME=… tools/e2e.sh` (slot, `--step e2e`) | `PASS` + `EXIT:0` (`e2e-pass.log`) |
| proof can fail | `SELFTEST=1 tools/e2e.sh` | `FAIL: selftest: …` + `EXIT:1` (`e2e-selftest.log`) |
| ids come from the pack | `NO_CONTENT=1 tools/e2e.sh` | `There is no structure with type …` + `PASS` + `EXIT:0` (`e2e-nocontent.log`) |
| exit-status gate | `python3 ports/tools/check-e2e-logs.py repurposed_structures --strict` | `logs=3 ok=3 missing-exit=0 bad-exit=0`, exit 0 |
| mineshaft gate | grep of `piece_limited.rs`, `worldgen.rs`, `processor.rs` + jar inventory | green: `layout=mineshaft` and all three processor data forms decode; 15 carryable + `mineshaft_end` Java type (`gate-mineshaft.log`) |
| mineshaft carry reproducible | `python3 tools/carry.py --check` | `carry --check: content/ matches the jar`, exit 0 (`carry-mineshaft.log`) |
| mineshaft content whole | `python3 tools/verify.py --resources <pin-matched 26.3>` | `PASS: every reference resolves and every shape is 26.3`, 39 structures / 8 sets / 221 pools / 90 processor lists / 422 templates / 68 placed features / 67 biome tags / 234 blocks (`verify-mineshaft.log`) |
| mineshaft red leg | `e2e-mineshaft.sh` against slice-1 content | `FAIL: mineshaft_birch added 0 rails, expected at least 1` + `EXIT:1` (`e2e-mineshaft-red.log`) |
| mineshaft green leg | `e2e-mineshaft.sh` against the carried content | 15 `Generated structure` replies + rail deltas; 10 generic starts read back with rails at y 9–42; `PASS` + `EXIT:0` (`e2e-mineshaft-pass.log`) |
| mineshaft control | `NO_CONTENT=1 e2e-mineshaft.sh` (no `--dev-mod`) | `FAIL: mineshaft_birch is not carried: There is no structure with type …` + `EXIT:1` (`e2e-mineshaft-nocontent.log`) |
| mineshaft selftest | `SELFTEST=1 e2e-mineshaft.sh` | `FAIL: selftest: the birch mineshaft has no purpur block` + `EXIT:1` (`e2e-mineshaft-selftest.log`) |
| package rebuilt | `cargo horizon-mod build` (slot, `BUILD_LOCAL=1`) + `cargo horizon-mod check` | 0.1.1, 1,096,139 B, 940 entries, sha256 `5d6f8898b1b8b4ae08880166545801dbdcc55a272e90ad2f31798882236a786f`; `no code: content only, nothing to run` |
| gates | `check-e2e-logs.py repurposed_structures --strict`, `verify-sdk-package.py repurposed_structures` | `logs=7 ok=7 missing-exit=0 bad-exit=0`, exit 0; `1/1 package(s) verified`, exit 0 (`sdk-gate.log`) |

## In-game transcript (from `e2e-pass.log`, abridged)

```
locate: {"chat":["The nearest repurposed_structures:outpost_oak is at [960, ~, -1472] (1751 blocks away)"],"ok":true}
place structure repurposed_structures:outpost_oak 896 80 -1536: {"chat":["Generated structure \"repurposed_structures:outpost_oak\" at 896, 80, -1536"],"ok":true}
at 896,-1536: added 351 oak planks
outpost at 896,-1536: 351 oak planks, 0 cobblestone, 191 oak fence, 1 chest
chest at 898 90 -1538: {"slots":[null,…,{"count":1,"item":"minecraft:iron_ingot"},…,
  {"count":1,"item":"minecraft:apple"},{"count":1,"item":"minecraft:wheat"},
  {"count":1,"item":"minecraft:experience_bottle"},{"count":1,"item":"minecraft:oak_log"}]}
place structure repurposed_structures:witch_hut_oak 1072 80 -2144: {"chat":["Generated structure \"repurposed_structures:witch_hut_oak\" at 1072, 80, -2144"],"ok":true}
witch hut at 1072,-2144: 84 oak planks added, 84 within 24, 116 oak logs near
place structure minecraft:end_city 3064 80 -89: {"chat":["Generated structure \"minecraft:end_city\" at 3064, 80, -89"],"ok":true}
end city at 3064,-89: 1933 purpur, 0 oak planks, 0 cobblestone (the port's markers are its own)
PASS: the outpost and the witch hut placed and read back; the vanilla control placed none of ours
EXIT:0
```

The counts are **deltas** measured around the player before and after the
`/place` command, so a start that generated naturally in the same world cannot
fake them; the vanilla `minecraft:end_city` placed through the same code path is
the differential (it adds purpur and none of the port's markers), and the
`SELFTEST=1` leg proves the read-back is an assertion (it fails on a block the
outpost does not have).

## Also checked, not part of the gate

- Every carried structure's biome tag resolves (`tools/verify.py`), and a
  located start (`/locate structure repurposed_structures:outpost_oak`) reports
  a position — the structure sets are registered and their start checks run.
- The 219 block ids in the carried templates all exist under the same id in the
  26.3 registry (`…/horizon-client/26.3/registries.json`), so no NBT was
  rewritten.
