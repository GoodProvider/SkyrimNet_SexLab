#!/usr/bin/env python3
"""Convert OStimNet per-scene descriptions into SkyrimNet_SexLab anidata 3.0 files keyed by SLAL id.

OStim ports of SLAL packs reuse the SLAL HKX byte-for-byte (one OStim scene per SLAL stage, actors permuted).
We hash both sides to recover SLAL id + stage + OStim-actor -> SLAL-position permutation per scene, then remap
`{{scenedata.actors.N}}` to `{{sl.actors.P}}`.

Tiers:
  A  hash      every actor HKX of the scene resolves to one SLAL id + stage
  B  inferred  unmatched scene whose matched siblings agree on id, perm, stage offset
  C  name      no usable OStim scene; name match + pronoun-derived perm (gated on Billyy agreement)

Existing hand-authored packs win, except "v1-style" files (some stage text lacks any {{...}} placeholder):
with --replace-v1 those are replaced when OStimNet (tier A/B) covers every stage they have.

Usage:
  python tools/ostimnet_to_anidata.py --dry-run --replace-v1 --report out.csv
  python tools/ostimnet_to_anidata.py --replace-v1
"""

from __future__ import annotations

import argparse
import csv
import difflib
import hashlib
import json
import os
import re
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
ANIM_DIR = REPO / "SKSE/Plugins/SkyrimNet_SexLab/animations"
CACHE = REPO / "tools/.cache/hkx_sketch.json"

STAGE_KEY_RE = re.compile(r"^stage[ _]?(\d+)$", re.IGNORECASE)
DESC_KEY_RE = re.compile(r"^(.*?)-(\d+)$")
SCENE_STEM_RE = re.compile(r"^(.*?)[-_](\d+)$")
ACTOR_TOKEN_RE = re.compile(r"\{\{\s*scenedata\.actors\.(\d+)\s*\}\}")
OTHER_TOKEN_RE = re.compile(r"\{\{\s*scenedata\.(?!actors\.\d+\s*\}\})[^}]*\}\}")
PRUNE = {"textures", "sound", "music", "interface", "scripts", "source", "seq", "strings", "video", ".git",
         "node_modules", "__pycache__", "fomod", "images", "docs"}
# Description-group / scene-group name aliases (normalized, lowercase alnum).
SCENE_PREFIX_ALIASES = [("billyyextbbillyy", "billyy"), ("billyyextbb", "billyy"), ("billyyext", "billyy")]
SLAL_PREFIX_ALIASES = [("bb", "billyy"), ("bbilly", "billyy")]
SKIP_C_RE = re.compile(r"(^|[a-z0-9])(af|adapted|hub)", re.IGNORECASE)
MALE_PRON = re.compile(r"\b(he|his|him|himself)\b", re.IGNORECASE)
FEMALE_PRON = re.compile(r"\b(she|her|hers|herself)\b", re.IGNORECASE)


META_KEYS = ("clothed", "orgasm_expected", "speaking_modifiers", "tags", "transitions")
AF_RE = re.compile(r"^([A-Z][a-z]+)Af(.+)$")


def is_variant(key: str) -> bool:
    """OStim-only variants (adapted furniture, swapped actors) lose to the base scene on the same SLAL stage."""
    return bool(AF_RE.match(key)) or "adapted" in key.lower() or "swapped" in key.lower()


def norm(s: str) -> str:
    return re.sub(r"[^a-z0-9]", "", s.lower())


def alias(n: str, table) -> str:
    for a, b in table:
        if n.startswith(a):
            return b + n[len(a):]
    return n


def sex_of(t: str) -> str:
    t = (t or "").lower()
    if "female" in t or t in ("f",):
        return "F"
    if "male" in t or t in ("m",):
        return "M"
    return "?"


# ---------------------------------------------------------------- discovery

def find_pack_dirs(roots, marker_parts, max_depth=4):
    """Dirs (≤ max_depth below a root) that contain the relative path marker_parts (case-insensitive)."""
    out = []
    seen = set()
    for root in roots:
        root = Path(root)
        if not root.is_dir():
            continue
        stack = [(root, 0)]
        while stack:
            d, depth = stack.pop()
            try:
                entries = {e.name.lower(): e for e in os.scandir(d) if e.is_dir()}
            except OSError:
                continue
            p, ok = d, True
            for part in marker_parts:
                sub = None
                try:
                    for e in os.scandir(p):
                        if e.is_dir() and e.name.lower() == part:
                            sub = Path(e.path)
                            break
                except OSError:
                    pass
                if sub is None:
                    ok = False
                    break
                p = sub
            if ok:
                rp = os.path.realpath(d)
                if rp not in seen:
                    seen.add(rp)
                    out.append((Path(d), p))
                continue
            if depth < max_depth:
                for name, e in entries.items():
                    if name in PRUNE or name == "meshes" or name == "skse":
                        continue
                    stack.append((Path(e.path), depth + 1))
    return out


def walk_files(base: Path, pred):
    for dp, dns, fns in os.walk(base):
        dns[:] = [x for x in dns if x.lower() not in PRUNE]
        for fn in fns:
            if pred(fn):
                yield Path(dp) / fn


def find_child_ci(d: Path, name: str):
    try:
        for e in os.scandir(d):
            if e.is_dir() and e.name.lower() == name:
                return Path(e.path)
    except OSError:
        pass
    return None


# ---------------------------------------------------------------- fingerprints

SKETCH_K = 48
CHUNK_SPLIT = re.compile(b"\x00{2,}")


class Fingerprinter:
    """Shift-tolerant HKX fingerprint: split on zero runs, hash chunks, keep the K smallest (bottom-k sketch).

    OStim ports re-save SLAL HKX (a few bytes inserted near the header shift every offset), so md5 fails while
    ~97% of the zero-delimited chunks still match. Unrelated HKX share ~20% (packfile boilerplate)."""

    def __init__(self, path: Path):
        self.path = path
        self.data = {}
        self.stop = set()
        self.dirty = False
        if path.exists():
            try:
                self.data = json.loads(path.read_text(encoding="utf-8"))
            except Exception:
                self.data = {}

    @staticmethod
    def chunks(p: Path):
        return {int.from_bytes(hashlib.blake2b(c, digest_size=6).digest(), "little")
                for c in CHUNK_SPLIT.split(p.read_bytes()) if len(c) >= 8}

    def init_stop(self, sample_paths, min_count=15, sample=1500):
        """Chunks common to many HKX (packfile boilerplate) are left out of sketches. Fixed once per cache."""
        meta = self.data.get("__meta__")
        if meta and "stop" in meta:
            self.stop = set(meta["stop"])
            return
        paths = sorted(sample_paths, key=lambda x: str(x).lower())
        step = max(1, len(paths) // sample)
        cnt = Counter()
        for q in paths[::step]:
            try:
                cnt.update(self.chunks(q))
            except OSError:
                pass
        self.stop = {v for v, c in cnt.items() if c >= min_count}
        self.data = {"__meta__": {"stop": sorted(self.stop)}}
        self.dirty = True

    def sketch(self, p: Path):
        st = p.stat()
        key = str(p).lower()
        ent = self.data.get(key)
        if ent and ent[0] == st.st_size and ent[1] == int(st.st_mtime) and len(ent) == 3:
            return ent[2]
        sk = sorted(self.chunks(p) - self.stop)[:SKETCH_K]
        self.data[key] = [st.st_size, int(st.st_mtime), sk]
        self.dirty = True
        return sk

    def save(self):
        if self.dirty:
            self.path.parent.mkdir(parents=True, exist_ok=True)
            self.path.write_text(json.dumps(self.data), encoding="utf-8")


# ---------------------------------------------------------------- SLAL index

def parse_fnis_list(path: Path):
    """Yield (event_lower, hkx_path) from an FNIS list."""
    base = path.parent
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.strip()
        if not line or line.startswith("'") or line.lower().startswith("version"):
            continue
        toks = line.split()
        hk = [i for i, t in enumerate(toks) if t.lower().endswith(".hkx")]
        if not hk or hk[0] < 1:
            continue
        i = hk[0]
        event = toks[i - 1]
        if event.startswith("-"):
            continue
        yield event.lower(), base / toks[i]


def build_slal(slal_roots):
    packs = find_pack_dirs(slal_roots, ["slanims", "json"])
    anims = {}  # id_lower -> dict
    events = defaultdict(list)  # event_lower -> [hkx paths]
    for mod, jdir in packs:
        for jf in sorted(jdir.glob("*.json")):
            try:
                d = json.loads(jf.read_text(encoding="utf-8-sig"))
            except Exception as e:
                print(f"WARN bad SLAL json {jf}: {e}", file=sys.stderr)
                continue
            for a in d.get("animations", []) or []:
                aid = a.get("id")
                if not aid or aid.lower() in anims:
                    continue
                actors = a.get("actors", []) or []
                anims[aid.lower()] = {
                    "id": aid,
                    "name": a.get("name", aid),
                    "mod": mod.name,
                    "types": [x.get("type", "") for x in actors],
                    "events": [[(s.get("id") or "").lower() for s in (x.get("stages") or [])] for x in actors],
                    "stages": max((len(x.get("stages") or []) for x in actors), default=0),
                }
        meshes = find_child_ci(mod, "meshes")
        if meshes:
            for lf in walk_files(meshes, lambda f: f.lower().startswith("fnis_") and f.lower().endswith("_list.txt")):
                for ev, hp in parse_fnis_list(lf):
                    events[ev].append(hp)
    return anims, events, packs


# ---------------------------------------------------------------- OStim index

def build_ostim(ostim_roots):
    packs = find_pack_dirs(ostim_roots, ["skse", "plugins", "ostim"])
    scenes = {}  # sceneid_lower -> dict
    for pack, odir in packs:
        meshes = find_child_ci(pack, "meshes")
        hkx = {}
        if meshes:
            for p in walk_files(meshes, lambda f: f.lower().endswith(".hkx")):
                hkx.setdefault(p.stem.lower(), p)
        for sf in walk_files(odir, lambda f: f.lower().endswith(".json")):
            if "scenes" not in [x.lower() for x in sf.parts]:
                continue
            try:
                d = json.loads(sf.read_text(encoding="utf-8-sig"))
            except Exception:
                continue
            if not isinstance(d, dict) or "actors" not in d:
                continue
            speeds = d.get("speeds") or []
            stem = speeds[0].get("animation") if speeds and isinstance(speeds[0], dict) else None
            actors = d.get("actors") or []
            files = []
            if stem:
                for i in range(len(actors)):
                    files.append(hkx.get(f"{stem}_{i}".lower()))
            ent = {"id": sf.stem, "file": sf, "pack": pack, "stem": stem,
                   "sex": [sex_of(a.get("intendedSex", "")) for a in actors], "hkx": files,
                   "has_hkx": bool(files) and all(files)}
            k = sf.stem.lower()
            old = scenes.get(k)
            if old is None or (ent["has_hkx"] and not old["has_hkx"]):
                scenes[k] = ent
    return scenes, packs


# ---------------------------------------------------------------- matching

def tier_a(scenes, anims, events, fp, min_share=0.7, max_post=60):
    """Return ({scene_lower: (id_lower, stage, perm)}, {scene_lower: [candidates]})."""
    file_hits = defaultdict(set)  # slal hkx path -> {(id_lower, pos, stage)}
    for aid, a in anims.items():
        for pos, evs in enumerate(a["events"]):
            for st, ev in enumerate(evs, 1):
                for hp in events.get(ev, []):
                    file_hits[hp].add((aid, pos, st))
    fp.init_stop(list(file_hits))
    index = defaultdict(list)
    sketches = {}
    n = 0
    for hp in file_hits:
        try:
            sk = fp.sketch(hp)
        except OSError:
            continue
        sketches[hp] = sk
        for v in sk:
            index[v].append(hp)
        n += 1
        if n % 5000 == 0:
            print(f"  sketched {n}/{len(file_hits)} SLAL HKX", flush=True)
            fp.save()
    index = {v: ps for v, ps in index.items() if len(ps) <= max_post}

    def lookup(p):
        sk = [v for v in fp.sketch(p) if v in index]
        if len(sk) < 8:
            return set()
        cnt = Counter()
        for v in sk:
            for hp in index[v]:
                cnt[hp] += 1
        best = max(cnt.values())
        if best < min_share * len(sk):
            return set()
        out = set()
        for hp, c in cnt.items():
            if c >= best - 2:  # identical HKX shared by several SLAL files
                out |= file_hits[hp]
        return out

    res, amb = {}, {}
    for k, s in scenes.items():
        if not s["has_hkx"]:
            continue
        cands = None
        per_actor = []
        for p in s["hkx"]:
            try:
                hits = lookup(p)
            except OSError:
                hits = set()
            per_actor.append(hits)
            ids = {(a, st) for a, _, st in hits}
            cands = ids if cands is None else cands & ids
            if not cands:
                break
        if not cands:
            continue
        good = []
        for aid, st in cands:
            if len(anims[aid]["types"]) != len(s["hkx"]):
                continue
            perm = [sorted(pos for a, pos, x in hits if a == aid and x == st) for hits in per_actor]
            chosen = assign(perm)
            if chosen is not None:
                good.append((aid, st, chosen))
        if len(good) == 1:
            res[k] = good[0]
        elif len(good) > 1:
            amb[k] = good
    return res, amb


def assign(options):
    out = []

    def rec(i, used):
        if i == len(options):
            return True
        for p in options[i]:
            if p not in used:
                out.append(p)
                if rec(i + 1, used | {p}):
                    return True
                out.pop()
        return False

    return list(out) if rec(0, frozenset()) else None


def split_scene(sid: str):
    m = SCENE_STEM_RE.match(sid)
    return (m.group(1), int(m.group(2))) if m else (sid, None)


def resolve_ambiguous(amb, anims):
    """Prefer the candidate whose SLAL id/name best matches the scene group name."""
    out = {}
    for k, cands in amb.items():
        g = alias(norm(split_scene(k)[0]), SCENE_PREFIX_ALIASES)
        best = None
        bscore = -1.0
        tie = False
        for aid, st, perm in cands:
            a = anims[aid]
            sc = max(difflib.SequenceMatcher(None, g, alias(norm(a["id"]), SLAL_PREFIX_ALIASES)).ratio(),
                     difflib.SequenceMatcher(None, g, norm(a["name"])).ratio())
            if sc > bscore + 1e-9:
                best, bscore, tie = (aid, st, perm), sc, False
            elif abs(sc - bscore) < 1e-9:
                tie = True
        if best and not tie:
            out[k] = best
    return out


def pronoun_sexes(text: str, n: int):
    """Guess each actor's sex from the first pronoun within 6 words after its first placeholder."""
    sexes = ["?"] * n
    for m in ACTOR_TOKEN_RE.finditer(text):
        i = int(m.group(1))
        if i >= n or sexes[i] != "?":
            continue
        tail = text[m.end():]
        nxt = ACTOR_TOKEN_RE.search(tail)
        if nxt:
            tail = tail[:nxt.start()]
        tail = " ".join(tail.split()[:6])
        mm, ff = MALE_PRON.search(tail), FEMALE_PRON.search(tail)
        if mm and (not ff or mm.start() < ff.start()):
            sexes[i] = "M"
        elif ff:
            sexes[i] = "F"
    return sexes


def perm_by_sex(sexes, types):
    tsex = [sex_of(t) for t in types]
    used = set()
    perm = []
    for s in sexes:
        pick = None
        for p, t in enumerate(tsex):
            if p not in used and (t == s or s == "?" or t == "?"):
                pick = p
                break
        if pick is None:
            return None
        used.add(pick)
        perm.append(pick)
    return perm


# ---------------------------------------------------------------- existing packs

def load_existing(out_dir: Path):
    ex = {}  # stem_lower -> list of (path, stages:set, v1:bool)
    for f in ANIM_DIR.glob("*/*.json"):
        if f.parent.resolve() == out_dir.resolve():
            continue
        try:
            d = json.loads(f.read_text(encoding="utf-8-sig"))
        except Exception:
            continue
        stages, v1 = set(), False
        for k, v in d.items():
            m = STAGE_KEY_RE.match(k) if isinstance(k, str) else None
            if not m:
                continue
            desc = v.get("description", v.get("Description", "")) if isinstance(v, dict) else v
            stages.add(int(m.group(1)))
            if not isinstance(desc, str) or "{{" not in desc:  # no actor placeholder, or empty
                v1 = True
        ex.setdefault(f.stem.lower(), []).append((f, stages, v1, {k.lower(): d[k] for k in d
                                                                  if k.lower() in META_KEYS}))
    return ex


# ---------------------------------------------------------------- main

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--slal-root", action="append")
    ap.add_argument("--ostim-root", action="append")
    ap.add_argument("--descriptions", default=str(REPO / "extern/OStimNet/SKSE/Plugins/OStimNet/animationsDescriptions"))
    ap.add_argument("--out", default=str(ANIM_DIR / "OStimNet"))
    ap.add_argument("--report")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--accept-fuzzy", action="store_true")
    ap.add_argument("--replace-v1", action="store_true")
    ap.add_argument("--preview-dir", help="with --dry-run: write the converted files here instead")
    ap.add_argument("--force-tier-c", action="store_true", help="write tier C even if the Billyy gate fails")
    args = ap.parse_args()
    slal_roots = args.slal_root or [str(REPO.parent), str(REPO / "animations")]
    ostim_roots = args.ostim_root or [str(REPO.parent), str(REPO / "animations")]
    out_dir = Path(args.out)

    print("indexing SLAL ...", flush=True)
    anims, events, spacks = build_slal(slal_roots)
    print(f"  {len(spacks)} SLAL packs, {len(anims)} animations, {len(events)} FNIS events")
    print("indexing OStim ...", flush=True)
    scenes, opacks = build_ostim(ostim_roots)
    print(f"  {len(opacks)} OStim packs, {len(scenes)} scenes, {sum(s['has_hkx'] for s in scenes.values())} with HKX")

    # descriptions
    descs = {}  # key -> (pack, text)
    for f in sorted(Path(args.descriptions).glob("*.json")):
        d = json.loads(f.read_text(encoding="utf-8-sig"))
        for k, v in d.items():
            if isinstance(v, str):
                descs[k] = (f.stem, v)
    print(f"  {len(descs)} description keys")

    # scene lookup for description keys: exact id, else aliased normalized group + stage
    alias_idx = {}
    for k, s in scenes.items():
        g, n = split_scene(s["id"])
        if n is None:
            continue
        alias_idx.setdefault((alias(norm(g), SCENE_PREFIX_ALIASES), n), []).append(k)

    def scene_for(key):
        k = key.lower()
        if k in scenes:
            return k, "exact"
        m = DESC_KEY_RE.match(key)
        if not m:
            return None, None
        g, n = m.group(1), int(m.group(2))
        c = alias_idx.get((alias(norm(g), SCENE_PREFIX_ALIASES), n), [])
        af = AF_RE.match(g)
        if not c and af:  # BillyyAfChairdildo -> BillyyExt_B_Billyy_ChairDildoA
            c = alias_idx.get((alias(norm(af.group(1) + af.group(2)), SCENE_PREFIX_ALIASES) + "a", n), [])
        c = [x for x in c if "swapped" not in x]
        if len(c) == 1:
            return c[0], "alias"
        hk = [x for x in c if scenes[x]["has_hkx"]]
        return (hk[0], "alias") if len(hk) == 1 else (None, None)

    # only hash scenes that some description can use
    used = {}
    for key in descs:
        sk, how = scene_for(key)
        if sk:
            used[sk] = scenes[sk]
    fp = Fingerprinter(CACHE)
    print(f"fingerprinting HKX for {len(used)} scenes ...", flush=True)
    a_res, amb = tier_a(used, anims, events, fp)
    a_res.update(resolve_ambiguous(amb, anims))
    fp.save()

    rows = []
    mapped = {}  # key -> dict(id, stage, perm, tier, pack, text)
    by_group = defaultdict(list)
    for key, (pack, text) in descs.items():
        m = DESC_KEY_RE.match(key)
        g, n = (m.group(1), int(m.group(2))) if m else (key, None)
        by_group[(pack, g)].append((key, n))

    sex_check = Counter()
    for (pack, g), items in by_group.items():
        hits = {}
        for key, n in items:
            sk, how = scene_for(key)
            if sk and sk in a_res:
                aid, st, perm = a_res[sk]
                hits[key] = (aid, st, perm, how, sk)
        # tier B: siblings agree on id/perm/offset
        agree = {(aid, tuple(perm), st - n) for k2, n in items if k2 in hits
                 for aid, st, perm, _, _ in [hits[k2]] if n is not None}
        for key, n in items:
            text = descs[key][1]
            if key in hits:
                aid, st, perm, how, sk = hits[key]
                tier = "A" if how == "exact" else "A-alias"
                s = scenes[sk]
                types = anims[aid]["types"]
                for i, p in enumerate(perm):
                    ok = s["sex"][i] == "?" or sex_of(types[p]) in ("?", s["sex"][i])
                    sex_check["ok" if ok else "mismatch"] += 1
                mapped[key] = dict(id=aid, stage=st, perm=perm, tier=tier, pack=pack, text=text, scene=sk)
            elif len(agree) == 1 and n is not None:
                aid, perm, off = next(iter(agree))
                st = n + off
                if 1 <= st <= anims[aid]["stages"]:
                    mapped[key] = dict(id=aid, stage=st, perm=list(perm), tier="B", pack=pack, text=text, scene="")
                else:
                    rows.append([key, pack, "unmatched", aid, st, "", "inferred stage out of range"])
            # else fall through to tier C below

    # tier C: groups with no A/B hit at all
    slal_by_norm = defaultdict(set)
    for aid, a in anims.items():
        slal_by_norm[alias(norm(a["id"]), SLAL_PREFIX_ALIASES)].add(aid)
        slal_by_norm[norm(a["name"])].add(aid)
    norm_keys = list(slal_by_norm)

    def tier_c_for(pack, g, items):
        if SKIP_C_RE.search(g[len(pack):] if g.lower().startswith(pack.lower()) else g):
            return None, "skip af/adapted/hub"
        ng = norm(g)
        c = slal_by_norm.get(ng, set())
        how = "name"
        if len(c) != 1:
            close = difflib.get_close_matches(ng, norm_keys, n=2, cutoff=0.9)
            if len(close) >= 1 and (len(close) == 1 or difflib.SequenceMatcher(None, ng, close[0]).ratio()
                                    > difflib.SequenceMatcher(None, ng, close[1]).ratio()):
                c = slal_by_norm[close[0]]
                how = "fuzzy"
        if len(c) != 1:
            return None, "no unique name match"
        aid = next(iter(c))
        a = anims[aid]
        maxn = max((n or 0) for _, n in items)
        if maxn > a["stages"]:
            return None, f"stages {maxn} > {a['stages']}"
        out = {}
        for key, n in items:
            text = descs[key][1]
            na = max([int(x) for x in ACTOR_TOKEN_RE.findall(text)] + [-1]) + 1
            if na > len(a["types"]):
                return None, "more actors than SLAL"
            perm = perm_by_sex(pronoun_sexes(text, na), a["types"])
            if perm is None:
                return None, "perm by sex failed"
            out[key] = (aid, n, perm, how)
        return out, ""

    # gate: tier C vs tier A on groups that have tier A (Billyy)
    gate_tot = gate_ok = 0
    for (pack, g), items in by_group.items():
        if pack != "Billyy":
            continue
        if not any(k in mapped and mapped[k]["tier"].startswith("A") for k, _ in items):
            continue
        c, _ = tier_c_for(pack, g, items)
        if not c:
            continue
        for key, (aid, st, perm, how) in c.items():
            if key in mapped and mapped[key]["tier"].startswith("A"):
                gate_tot += 1
                mk = mapped[key]
                gate_ok += int(mk["id"] == aid and mk["stage"] == st and mk["perm"] == perm)
    gate = gate_ok / gate_tot if gate_tot else 0.0
    gate_pass = gate >= 0.9 or args.force_tier_c
    print(f"tier C gate on Billyy: {gate_ok}/{gate_tot} = {gate:.1%} -> {'PASS' if gate_pass else 'FAIL'}")

    for (pack, g), items in by_group.items():
        if any(k in mapped for k, _ in items):
            for key, _ in items:
                if key not in mapped and not any(r[0] == key for r in rows[-len(items):]):
                    sk, _how = scene_for(key)
                    rows.append([key, pack, "unmatched", "", "", "",
                                 "no hash match; siblings disagree" if sk else "no scene file; siblings disagree"])
            continue
        c, why = tier_c_for(pack, g, items)
        if not c:
            for key, _ in items:
                rows.append([key, pack, "unmatched", "", "", "", why or "no scene/hash"])
            continue
        for key, (aid, st, perm, how) in c.items():
            if how == "fuzzy" and not args.accept_fuzzy:
                rows.append([key, pack, "fuzzy-skipped", anims[aid]["id"], st, perm, "use --accept-fuzzy"])
            elif not gate_pass:
                rows.append([key, pack, "C-gated", anims[aid]["id"], st, perm, f"gate {gate:.1%}"])
            else:
                mapped[key] = dict(id=aid, stage=st, perm=perm, tier="C-" + how, pack=pack, text=descs[key][1],
                                   scene="")

    # swapped variants: drop if base mapped
    for key in list(mapped):
        if "swapped" in key.lower():
            base = re.sub(r"(?i)swapped.*?(?=-\d+$)", "", key)
            if base != key and base in mapped:
                rows.append([key, mapped[key]["pack"], "skipped-swapped", anims[mapped[key]["id"]]["id"],
                             mapped[key]["stage"], mapped[key]["perm"], f"base {base}"])
                del mapped[key]

    # precedence per (id, stage)
    rank = lambda t: {"A": 0, "A-alias": 1, "B": 2}.get(t, 3)
    per_id = defaultdict(dict)
    for key in sorted(mapped, key=lambda k: (is_variant(k), rank(mapped[k]["tier"]), k)):
        mk = mapped[key]
        slot = per_id[mk["id"]]
        if mk["stage"] in slot:
            rows.append([key, mk["pack"], "dup-stage", anims[mk["id"]]["id"], mk["stage"], mk["perm"],
                         f"lost to {slot[mk['stage']]['key']}"])
            continue
        slot[mk["stage"]] = dict(mk, key=key)

    # existing packs
    existing = load_existing(out_dir)
    name_to_id = {}
    for aid, a in anims.items():
        name_to_id.setdefault(a["name"].lower(), aid)
    replace = []
    carry = {}  # aid -> metadata kept from replaced v1 files
    write = {}
    for aid, slot in per_id.items():
        ex = existing.get(aid, []) + existing.get(anims[aid]["name"].lower(), [])
        tiers = {v["tier"] for v in slot.values()}
        if ex:
            if any(not v1 for _, _, v1, _ in ex):
                for st, v in slot.items():
                    rows.append([v["key"], v["pack"], "skipped-existing", anims[aid]["id"], st, v["perm"],
                                 "; ".join(str(p.relative_to(ANIM_DIR)) for p, _, _, _ in ex)])
                continue
            need = set().union(*(s for _, s, _, _ in ex))
            ab = all(t in ("A", "A-alias", "B") for t in tiers)
            if not (args.replace_v1 and ab and need <= set(slot)):
                for st, v in slot.items():
                    rows.append([v["key"], v["pack"], "v1-kept-partial", anims[aid]["id"], st, v["perm"],
                                 f"existing stages {sorted(need)} vs ostimnet {sorted(slot)} tiers {sorted(tiers)}"])
                continue
            replace.extend(p for p, _, _, _ in ex)
            for _, _, _, meta in ex:
                for mk_, mv in meta.items():
                    carry.setdefault(aid, {}).setdefault(mk_, mv)
        write[aid] = slot

    # convert + write
    unknown_tokens = Counter()
    write_dir = Path(args.preview_dir) if args.dry_run and args.preview_dir else (None if args.dry_run else out_dir)
    if write_dir:
        write_dir.mkdir(parents=True, exist_ok=True)
    for aid, slot in sorted(write.items()):
        a = anims[aid]
        doc = {"version": "3.0", "creator": "OStimNet (converted)"}
        doc.update(carry.get(aid, {}))
        prev = out_dir / f"{a['id']}.json"
        if prev.exists():  # keep metadata carried from replaced v1 files on earlier runs
            try:
                old = json.loads(prev.read_text(encoding="utf-8"))
                for mk_ in META_KEYS:
                    if mk_ in old:
                        doc.setdefault(mk_, old[mk_])
            except Exception:
                pass
        for st in sorted(slot):
            v = slot[st]
            perm = v["perm"]
            for t in OTHER_TOKEN_RE.findall(v["text"]):
                unknown_tokens[t] += 1
            text = ACTOR_TOKEN_RE.sub(
                lambda m: "{{sl.actors.%d}}" % perm[int(m.group(1))] if int(m.group(1)) < len(perm) else m.group(0),
                v["text"])
            doc[f"stage {st}"] = {"description": text}
            rows.append([v["key"], v["pack"], "written-" + v["tier"], a["id"], st, perm,
                         "replaces v1" if aid in {r.stem.lower() for r in replace} else ""])
        if write_dir:
            (write_dir / f"{a['id']}.json").write_text(json.dumps(doc, ensure_ascii=False, indent=2) + "\n",
                                                     encoding="utf-8")
    if args.replace_v1 and not args.dry_run:
        for p in replace:
            r = subprocess.run(["git", "rm", "-q", str(p)], cwd=REPO)
            if r.returncode and p.exists():
                p.unlink()

    # summary
    print(f"\nwritten ids: {len(write)}  stages: {sum(len(s) for s in write.values())}")
    print(f"v1 files {'to replace' if args.dry_run else 'replaced'}: {len(replace)}")
    for p in sorted(replace):
        print(f"  - {p.relative_to(ANIM_DIR)}")
    print(f"intendedSex vs SLAL type on tier A actors: {dict(sex_check)}")
    if unknown_tokens:
        print(f"other scenedata tokens: {dict(unknown_tokens)}")
    summ = defaultdict(Counter)
    for r in rows:
        summ[r[1]][r[2]] += 1
    print("\nper pack:")
    for pack in sorted(summ):
        print(f"  {pack:42s} " + ", ".join(f"{k}={v}" for k, v in sorted(summ[pack].items())))
    if args.report:
        with open(args.report, "w", newline="", encoding="utf-8") as fh:
            w = csv.writer(fh)
            w.writerow(["key", "pack", "status", "slal_id", "stage", "perm", "reason"])
            w.writerows(sorted(rows, key=lambda r: (r[1], r[0])))
        print(f"report: {args.report}")


if __name__ == "__main__":
    main()
