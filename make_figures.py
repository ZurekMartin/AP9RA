import argparse
import glob
import json
import os
import sys
from datetime import datetime

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from scipy.stats import beta

parser = argparse.ArgumentParser()
parser.add_argument("--progress", type=int, required=True)
parser.add_argument("--experiments", required=True)
parser.add_argument("--out", default=".")
ARGS = parser.parse_args()

PREFIX = f"fig_p{ARGS.progress:02d}_"
EXPERIMENTS = os.path.abspath(ARGS.experiments)
RUNS = os.path.join(EXPERIMENTS, "runs")
LIVE = os.path.join(EXPERIMENTS, "live")
DATA_ROOT = os.path.dirname(EXPERIMENTS)

BLUE, ORANGE, GREEN, GREY, RED, LIGHT = "#1f5f9e", "#d9741a", "#3a9a6a", "#8a8a8a", "#b23b2e", "#c9c9c9"
CHANCE = 100 / 12
ALL_MODELS = [f"m{i}" for i in range(1, 13)]

GROUP_NAMES = {"edges": "hrany", "stability": "stabilita", "carrier": "nosná", "timing": "časování", "rise": "náběh",
               "frequency": "kmitočet", "fall": "doběh"}
GROUP_WITHOUT = {"edges": "hran", "stability": "stability", "carrier": "nosné", "timing": "časování", "rise": "náběhu",
                 "frequency": "kmitočtu", "fall": "doběhu"}

plt.rcParams.update({"font.size": 8, "axes.spines.top": False, "axes.spines.right": False, "font.family": "sans-serif",
                     "pdf.fonttype": 42})


def short(m):
    return m.upper()


def cp(hits, n):
    low = 0.0 if hits == 0 else beta.ppf(0.025, hits, n - hits + 1)
    high = 1.0 if hits == n else beta.ppf(0.975, hits + 1, n - hits)
    return float(low), float(high)


def session_range(sessions):
    return sessions[0] if len(sessions) == 1 else f"{sessions[0]}–{sessions[-1]}"


def load_runs():
    runs = []
    for path in sorted(glob.glob(os.path.join(RUNS, "*_benchmark_*.json"))):
        if path.endswith(".detail.json"):
            continue
        with open(path) as f:
            d = json.load(f)
        d["_id"] = os.path.basename(path)[: -len(".json")]
        runs.append(d)
    return sorted(runs, key=lambda r: r["time"])


def current(run):
    return run["variants"][0]["models"]


def load_detail(run):
    with open(os.path.join(RUNS, run["_id"] + ".detail.json")) as f:
        return json.load(f)


def freezes(runs):
    chosen = {}
    for r in runs:
        if (r.get("note") or "").startswith("Zmrazení"):
            chosen[(tuple(r["sessions"]), r.get("config_id"), r["note"])] = r
    return sorted(chosen.values(), key=lambda r: r["time"])


def freeze_label(seq, i):
    r = seq[i]
    label = session_range(r["sessions"])
    if i and seq[i - 1]["sessions"] == r["sessions"] and seq[i - 1].get("config_id") != r.get("config_id"):
        label += "\nnové nast."
    return label


def used_tests():
    sys.path.insert(0, os.path.dirname(DATA_ROOT))
    try:
        from rffp.core.session import Session
        from rffp.core.storage import index_records
    except ImportError:
        print("rffp není dostupné, platnost živých testů se nekontroluje")
        return None
    used = set()
    for name in sorted(os.listdir(DATA_ROOT)):
        if os.path.isfile(os.path.join(DATA_ROOT, name, "_session.json")):
            for r in index_records(Session(DATA_ROOT, name)):
                if r["type"] == "test" and r["used"] and r["exists"]:
                    used.add(r["stem"])
    return used


if ARGS.progress == 3:
    RUN_LIST = load_runs()
    FREEZES = freezes(RUN_LIST)
    MODEL_RUN = FREEZES[-1]
    BASE_RUN = next((r for r in reversed(FREEZES[:-1]) if r["sessions"] == MODEL_RUN["sessions"]
                     and r.get("config_id") != MODEL_RUN.get("config_id")), None)
    TRAIN = MODEL_RUN["sessions"]
    ACTIVE = set(current(MODEL_RUN))
    FIT_LABEL = session_range(TRAIN)

    USED = used_tests()
    FROZEN = {}
    for path in sorted(glob.glob(os.path.join(LIVE, "*.json"))):
        with open(path) as f:
            d = json.load(f)
        if d.get("prospective") and (USED is None or d["stem"] in USED):
            FROZEN.setdefault(d["session"], []).append(d)
    SESSIONS = sorted(FROZEN)
    NEWEST = SESSIONS[-1]
    POOLED = SESSIONS[1:]


def color(m):
    return BLUE if m in ACTIVE else GREY


def has(session, m):
    return session in FROZEN and m in FROZEN[session][0]["results"]


def counts(session, m):
    rows = [d["results"][m] for d in FROZEN[session] if m in d["results"]]
    ok = sum(r["id_ok"] for r in rows)
    rej = sum((not r["id_ok"]) and r["device"] == "" for r in rows)
    return ok, rej, len(rows) - ok - rej, len(rows)


def ratio(session, m):
    ok, _, _, n = counts(session, m)
    return 100 * ok / n


def pooled(m, sessions=None):
    ok = n = 0
    for s in sessions or POOLED:
        if has(s, m):
            a, _, _, b = counts(s, m)
            ok, n = ok + a, n + b
    return ok, n


def trained_on(session):
    return session_range(FROZEN[session][0]["models_sessions"])


def save(fig, name):
    fig.savefig(os.path.join(ARGS.out, PREFIX + name + ".pdf"))
    plt.close(fig)


def spread(values, gap):
    out, last = [], -1e9
    for y in values:
        last = max(y, last + gap)
        out.append(last)
    return out


def fig_zmrazene():
    fig, axs = plt.subplots(1, 2, figsize=(8.2, 3.6), gridspec_kw={"width_ratios": [1, 1.25]}, constrained_layout=True)
    ax = axs[0]
    for m in ALL_MODELS:
        xs = [i for i, s in enumerate(SESSIONS) if has(s, m)]
        if xs:
            ax.plot(xs, [ratio(SESSIONS[i], m) for i in xs], "-o", color=color(m), lw=1.0 if m not in ACTIVE else 1.3,
                    ms=2.5 if m not in ACTIVE else 3, alpha=0.8 if m not in ACTIVE else 1)
    for x in sorted({max(i for i, s in enumerate(SESSIONS) if has(s, m)) for m in ALL_MODELS if any(has(s, m) for s in SESSIONS)}):
        group = sorted((ratio(SESSIONS[x], m), m) for m in ALL_MODELS
                       if has(SESSIONS[x], m) and max(i for i, s in enumerate(SESSIONS) if has(s, m)) == x)
        for (y, m), yy in zip(group, spread([g[0] for g in group], 4.2)):
            ax.text(x + 0.07, yy, short(m), color=color(m), fontsize=6.5, va="center")
    ax.axhline(CHANCE, color="black", ls="--", lw=0.7)
    ax.text(-0.12, CHANCE + 1.5, "náhoda", fontsize=6)
    ax.set_xticks(range(len(SESSIONS)), [f"{s}\n[{trained_on(s)}]" for s in SESSIONS], fontsize=7)
    ax.set_xlabel("testovaná session [session v tréninku]")
    ax.set_xlim(-0.15, len(SESSIONS) - 0.5)
    ax.set_ylim(0, 116)
    ax.set_ylabel("správné ID a DŮVĚRYHODNÉ [%]")
    ax.set_title("(a) testovaná session, zmrazený model", fontsize=8, loc="left")

    ax = axs[1]
    evaluated = [m for m in ALL_MODELS if has(NEWEST, m)]
    order = sorted(evaluated, key=lambda m: (counts(NEWEST, m)[0], -int(m[1:])))
    skipped = [m for m in ALL_MODELS if not has(NEWEST, m)]
    n_tests = len(FROZEN[NEWEST])
    for i, m in enumerate(skipped):
        ax.text(1.5, i, "vypnut, nehodnocen", va="center", fontsize=6.5, color=GREY)
    for k, m in enumerate(order):
        i = len(skipped) + k
        ok, rej, wr, n = counts(NEWEST, m)
        ax.barh(i, 100 * ok / n, color=color(m), height=0.7)
        ax.barh(i, 100 * rej / n, left=100 * ok / n, color=LIGHT, height=0.7)
        ax.barh(i, 100 * wr / n, left=100 * (ok + rej) / n, color=RED, height=0.7)
        low, high = cp(ok, n)
        ax.plot([100 * low, 100 * high], [i, i], color="black", lw=0.8)
        ax.text(101.5, i, f"{ok}/{n}", va="center", fontsize=6.5)
    ax.set_yticks(range(len(skipped) + len(order)), [short(m) for m in skipped + order])
    ax.set_xlim(0, 112)
    ax.set_xlabel(f"podíl testů zařízení v {NEWEST} [%]")
    ax.set_title(f"(b) {NEWEST} ({n_tests} testů): rozhodnutí modelu", fontsize=8, loc="left")
    handles = [plt.Rectangle((0, 0), 1, 1, color=c) for c in (BLUE, LIGHT, RED)]
    ax.legend(handles, ["správné ID, DŮVĚRYHODNÉ", "NEDŮVĚRYHODNÉ nebo PODOBNÉ", "jiné zařízení, DŮVĚRYHODNÉ"],
              fontsize=6, loc="upper center", bbox_to_anchor=(0.5, -0.17), ncol=3, frameon=False, columnspacing=1.0,
              handlelength=1.2)
    save(fig, "zmrazene")


def fig_souhrn():
    order = sorted(ALL_MODELS, key=lambda m: (pooled(m)[0] / max(pooled(m)[1], 1), -int(m[1:])))
    fig, ax = plt.subplots(figsize=(8.2, 3.8), constrained_layout=True)
    marks = {POOLED[0]: ("o", 0.35), POOLED[-1]: ("s", 1.0)}
    for i, m in enumerate(order):
        ok, n = pooled(m)
        if not n:
            continue
        low, high = cp(ok, n)
        ax.plot([100 * low, 100 * high], [i, i], color=color(m), lw=2.2, alpha=0.35, zorder=1)
        for s in POOLED:
            if has(s, m):
                mk, alpha = marks.get(s, ("^", 0.7))
                ax.scatter(ratio(s, m), i, s=14, marker=mk, color=color(m), alpha=alpha, zorder=2)
        ax.scatter(100 * ok / n, i, s=46, marker="D", color=color(m), edgecolor="black", lw=0.7, zorder=3)
        ax.text(102, i, f"{ok}/{n}", va="center", fontsize=6.5)
    ax.set_yticks(range(len(order)), [short(m) for m in order])
    ax.set_xlim(0, 112)
    ax.set_xlabel("správné ID a DŮVĚRYHODNÉ [%]")
    ax.scatter([], [], s=46, marker="D", color=BLUE, edgecolor="black", lw=0.7,
               label=f"souhrn {POOLED[0]}–{POOLED[-1]} s 95% intervalem (aktivní)")
    ax.scatter([], [], s=46, marker="D", color=GREY, edgecolor="black", lw=0.7, label="souhrn (vypnuté modely, bez nejnovější session)")
    for s in POOLED:
        mk, alpha = marks.get(s, ("^", 0.7))
        ax.scatter([], [], s=14, marker=mk, color=BLUE, alpha=alpha, label=f"{s} (trénink {trained_on(s)})")
    ax.legend(fontsize=6.5, loc="upper left", frameon=False)
    save(fig, "souhrn")


def fig_pred_po():
    fig, axs = plt.subplots(1, 3, figsize=(8.2, 3.1), constrained_layout=True)
    labels = [freeze_label(FREEZES, i) for i in range(len(FREEZES))]
    panels = (("id_open", "(a) T1: ID open-set [%]"), ("frr", "(b) T1: FRR [%]"),
              ("live_lodo_reject", "(c) neznámé není DŮVĚRYHODNÉ [%]"))
    for ax, (key, title) in zip(axs, panels):
        for m in ALL_MODELS:
            xs = [i for i, r in enumerate(FREEZES) if m in current(r) and current(r)[m].get(key) is not None]
            if xs:
                ax.plot(xs, [100 * current(FREEZES[i])[m][key] for i in xs], "-o", color=color(m),
                        lw=1.2 if m in ACTIVE else 0.9, ms=2.6, alpha=1 if m in ACTIVE else 0.8)
        ends = {}
        for m in ALL_MODELS:
            xs = [i for i, r in enumerate(FREEZES) if m in current(r) and current(r)[m].get(key) is not None]
            if xs:
                ends.setdefault(max(xs), []).append((100 * current(FREEZES[max(xs)])[m][key], m))
        for x, group in ends.items():
            group.sort()
            for (y, m), yy in zip(group, spread([g[0] for g in group], 4.5)):
                ax.text(x + 0.08, yy, short(m), color=color(m), fontsize=5.8, va="center")
        ax.set_xticks(range(len(FREEZES)), labels, fontsize=6.5)
        ax.set_xlim(-0.2, len(FREEZES) - 0.4)
        ax.set_ylim(0, 110)
        ax.set_title(title, fontsize=8, loc="left")
    save(fig, "pred_po")


def fig_zarizeni():
    tests = FROZEN[NEWEST]
    devices = sorted({d["truth_id"] for d in tests})
    grid = np.full((len(ALL_MODELS), len(devices)), np.nan)
    for i, m in enumerate(ALL_MODELS):
        if has(NEWEST, m):
            for j, dv in enumerate(devices):
                grid[i, j] = np.mean([d["results"][m]["id_ok"] for d in tests if d["truth_id"] == dv])
    order = sorted(range(len(ALL_MODELS)), key=lambda i: (np.isnan(grid[i]).all(), -np.nansum(grid[i]) if not np.isnan(grid[i]).all() else 0, i))
    grid = grid[order]
    names = [short(ALL_MODELS[i]) + ("" if has(NEWEST, ALL_MODELS[i]) else " (vypnut)") for i in order]
    fig, ax = plt.subplots(figsize=(8.2, 3.2), constrained_layout=True)
    cmap = plt.get_cmap("Blues").copy()
    cmap.set_bad("#eeeeee")
    im = ax.imshow(100 * np.ma.masked_invalid(grid), cmap=cmap, vmin=0, vmax=100, aspect="auto")
    for i in range(grid.shape[0]):
        for j in range(grid.shape[1]):
            if not np.isnan(grid[i, j]):
                ax.text(j, i, f"{100 * grid[i, j]:.0f}", ha="center", va="center", fontsize=6,
                        color="white" if grid[i, j] > 0.6 else "black")
    ax.set_xticks(range(len(devices)), devices)
    ax.set_yticks(range(len(names)), names)
    ax.set_xlabel("zařízení (D00 originál, D01–D10 univerzální klíčky, D11 Flipper)")
    cb = fig.colorbar(im, ax=ax, pad=0.01)
    cb.set_label("správné ID a DŮVĚRYHODNÉ [%]", fontsize=7)
    ax.spines[:].set_visible(False)
    save(fig, "zarizeni")


def last_metric(m, key):
    for r in reversed(FREEZES):
        if m in current(r) and current(r)[m].get(key) is not None:
            return current(r)[m][key]
    return None


OFFSETS = {"m1": (-5.5, 1.6), "m2": (1.6, 1.0), "m8": (-5.5, -3.2), "m11": (1.6, -2.0), "m3": (1.6, -0.6),
           "m12": (-6.5, 1.8), "m10": (1.6, -2.4)}


def fig_odmitani():
    panels = 2 if BASE_RUN else 1
    fig, axs = plt.subplots(1, panels, figsize=(8.2, 3.3), gridspec_kw={"width_ratios": [1.1, 1][:panels]},
                            constrained_layout=True)
    axs = np.atleast_1d(axs)
    ax = axs[0]
    for m in ALL_MODELS:
        ok, n = pooled(m)
        y, frr = last_metric(m, "live_lodo_reject"), last_metric(m, "frr")
        if not n or y is None:
            continue
        x = 100 * ok / n
        ax.scatter(x, 100 * y, s=18 + 130 * (frr or 0), color=color(m), alpha=0.85, edgecolor="white", lw=0.5)
        dx, dy = OFFSETS.get(m, (1.4, 1.4))
        ax.text(x + dx, 100 * y + dy, short(m), fontsize=6.5, color=color(m))
    ax.set_xlim(20, 105)
    ax.set_ylim(45, 100)
    ax.set_xlabel(f"prospektivní ID {POOLED[0]}–{POOLED[-1]} [%]")
    ax.set_ylabel("neznámé zařízení není DŮVĚRYHODNÉ [%]")
    ax.set_title("(a) ID × neznámé zařízení (velikost = FRR)", fontsize=8, loc="left")
    if BASE_RUN:
        a, b = current(BASE_RUN), current(MODEL_RUN)
        models = [m for m in ALL_MODELS if m in a and m in b]
        y = np.arange(len(models))
        d_id = [100 * (b[m]["id_open"] - a[m]["id_open"]) for m in models]
        d_rej = [100 * (b[m]["live_lodo_reject"] - a[m]["live_lodo_reject"]) for m in models]
        ax = axs[1]
        ax.barh(y - 0.19, d_id, 0.36, color=BLUE, label="ID open-set (T1)")
        ax.barh(y + 0.19, d_rej, 0.36, color=ORANGE, label="neznámé NEDŮVĚRYHODNÉ")
        ax.axvline(0, color="black", lw=0.7)
        ax.set_yticks(y, [short(m) for m in models])
        ax.invert_yaxis()
        ax.set_xlabel("změna [procentní body]")
        ax.legend(fontsize=6.5, frameon=False, loc="lower right")
        ax.set_title(f"(b) nové nastavení modelů, trénink {FIT_LABEL}", fontsize=7.5, loc="left")
    save(fig, "odmitani")


def variant_label(groups, cur):
    g = set(groups)
    if g == cur:
        return "aktuální výběr"
    if len(g) == 1:
        return None
    if g < cur and len(cur - g) == 1:
        return "bez " + GROUP_WITHOUT[next(iter(cur - g))]
    if g > cur and len(g - cur) == 1:
        return "+ " + GROUP_NAMES[next(iter(g - cur))]
    if g > cur:
        return "všechny příznaky"
    return None


def fig_sady_priznaku():
    cur = set(MODEL_RUN["variants"][0]["groups"])
    new = {v["id"]: v for v in MODEL_RUN["variants"]}
    old = {v["id"]: v for v in BASE_RUN["variants"]} if BASE_RUN else {}
    models = [m for m in ALL_MODELS if m in ACTIVE and (not BASE_RUN or m in current(BASE_RUN))]
    rows = [(vid, variant_label(v["groups"], cur)) for vid, v in new.items()]
    rows = [(vid, lab) for vid, lab in rows if lab and (not BASE_RUN or vid in old)]
    fig, ax = plt.subplots(figsize=(8.2, 3.0), constrained_layout=True)
    y = np.arange(len(rows))
    series = [(0.19, new, BLUE, "nové nastavení")] if not BASE_RUN else [(-0.19, old, LIGHT, "původní nastavení"),
                                                                       (0.19, new, BLUE, "nové nastavení")]
    for off, src, col, lab in series:
        vals = [100 * np.mean([src[vid]["models"][m]["id_open"] for m in models if m in src[vid]["models"]])
                for vid, _ in rows]
        ax.barh(y + off, vals, 0.36, color=col, label=lab)
        for yy, v in zip(y + off, vals):
            ax.text(v + 0.8, yy, f"{v:.0f}", va="center", fontsize=6)
    ax.set_yticks(y, [label for _, label in rows])
    ax.invert_yaxis()
    ax.set_xlim(0, 100)
    ax.set_xlabel(f"T1 ({FIT_LABEL}): ID open-set, průměr {len(models)} aktivních modelů [%]")
    ax.legend(fontsize=6.5, frameon=False, loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=2)
    save(fig, "sady_priznaku")


def summary():
    print("progress", ARGS.progress, "model run", MODEL_RUN["_id"], "trénink", FIT_LABEL, "base", BASE_RUN["_id"] if BASE_RUN else None)
    print("aktivní", sorted(ACTIVE, key=lambda m: int(m[1:])), "testované session", {s: len(FROZEN[s]) for s in SESSIONS})
    print("model " + " ".join(f"{s:>9}" for s in SESSIONS) + "   souhrn")
    for m in ALL_MODELS:
        cells = []
        for s in SESSIONS:
            if has(s, m):
                ok, rej, wr, n = counts(s, m)
                cells.append(f"{ok}/{n}({rej}r,{wr}w)")
            else:
                cells.append("-")
        ok, n = pooled(m)
        low, high = cp(ok, n) if n else (0, 0)
        print(f"{m:5}" + " ".join(f"{c:>9}" for c in cells), f"  {ok}/{n} {100 * ok / max(n, 1):.0f}% [{100 * low:.0f},{100 * high:.0f}]")
    print("generated", datetime.now().isoformat(timespec="seconds"))


if __name__ == "__main__" and ARGS.progress == 3:
    fig_zmrazene()
    fig_souhrn()
    fig_pred_po()
    fig_zarizeni()
    fig_odmitani()
    fig_sady_priznaku()
    summary()

P4_NAMES = {"m3": "M3 Random Forest", "m4": "M4 SVM RBF", "m5": "M5 kNN", "m7": "M7 Isolation Forest",
            "m9": "M9 PLDA", "m10": "M10 RDA", "m18": "M18 t-RDA", "m19": "M19 hier. PLDA", "m22": "M22 GMM-UBM",
            "m23": "M23 Parzen PNN", "m38": "M38 bagging RDA", "m40": "M40 adapt. Parzen"}
P4_BASELINE = {"m3", "m4", "m5", "m7"}
P4_BAD_RUNS = {"20261201-010511", "20261202-212934"}
DIST_COLORS = {"100": BLUE, "200": GREEN, "300": ORANGE}


def p4_spread(values, gap=0.07):
    t = spread([np.log10(v + 2) for v in values], gap)
    return [10 ** v - 2 for v in t]


def p4_color(m):
    return GREY if m in P4_BASELINE else BLUE


def p4_runs():
    out = []
    for r in load_runs():
        models = {m: x for m, x in current(r).items() if x.get("hter") is not None}
        if models and r["_id"][:15] not in P4_BAD_RUNS:
            out.append((r, models))
    return out


def p4_last():
    r = load_runs()[-1]
    return r, current(r), load_detail(r)["variants"]["current"]


def p4_data(run):
    import re
    used, dropped, live = {}, {}, {}
    for rec in run["data"]["records"]:
        session, stem, kind, valid, trained = rec[0], rec[1], rec[2], rec[5], rec[8]
        dist = re.search(r"_d(\d+)cm", stem).group(1)
        key = (session, dist)
        if kind == "signal" and trained:
            used[key] = used.get(key, 0) + 1
        elif kind == "signal" and not valid:
            dropped[key] = dropped.get(key, 0) + 1
        elif kind == "test" and valid:
            live[key] = live.get(key, 0) + 1
    return used, dropped, live


def fig_p4_data(run):
    used, dropped, live = p4_data(run)
    sessions = run["sessions"]
    x = np.arange(len(sessions))
    fig, axs = plt.subplots(1, 3, figsize=(8.2, 2.7), constrained_layout=True)
    for ax, src, title, scale in ((axs[0], used, "(a) stisky v tréninku", 8), (axs[1], live, "(b) živé testy", 1),
                                  (axs[2], dropped, "(c) vyřazené záznamy (opakovány)", 1)):
        bottom = np.zeros(len(sessions))
        for dist, col in DIST_COLORS.items():
            vals = np.array([scale * src.get((s, dist), 0) for s in sessions])
            ax.bar(x, vals, 0.7, bottom=bottom, color=col, label=f"{dist} cm")
            bottom += vals
        for xx, v in zip(x, bottom):
            ax.text(xx, v + bottom.max() * 0.02, f"{int(v)}", ha="center", fontsize=6)
        ax.set_xticks(x, sessions, fontsize=6.5)
        ax.set_ylim(0, bottom.max() * 1.15)
        ax.set_title(title, fontsize=8, loc="left")
    axs[0].legend(fontsize=6.5, frameon=False, loc="upper left")
    save(fig, "data")


def fig_p4_vyvoj(runs):
    fig, ax = plt.subplots(figsize=(8.2, 2.7), constrained_layout=True)
    t = [datetime.fromisoformat(r["time"]) for r, _ in runs]
    x = np.arange(len(runs))
    series = (("hter", "HTER (vynechaná session)", BLUE, "-o"), ("prospective_hter", "prospektivní HTER", ORANGE, "-s"),
              ("live_hter", "živé testy HTER", GREEN, "-^"))
    for key, label, col, style in series:
        y = [100 * min(v[key] for v in models.values() if v.get(key) is not None) for _, models in runs]
        ax.plot(x, y, style, color=col, ms=3, lw=1.2, label=label)
        ax.text(x[-1] + 0.25, y[-1], f"{y[-1]:.1f}", color=col, fontsize=6.5, va="center")
    ax.set_xticks(x, [d.strftime("%d. %m.\n%H:%M") for d in t], fontsize=5.5)
    ax.set_xlim(-0.5, len(runs) - 0.2)
    ax.set_ylim(0, None)
    ax.set_ylabel("nejlepší model běhu [%]")
    ax.set_xlabel("běh Natrénovat (S01–S07)")
    ax.legend(fontsize=6.5, frameon=False, loc="upper right")
    save(fig, "vyvoj")


def p4_order(models):
    return sorted(models, key=lambda m: (m in P4_BASELINE, models[m]["hter"]))


def fig_p4_prospektivne(models, detail):
    order = p4_order(models)
    folds = list(next(iter(detail.values()))["prospective_by_fold"])
    fig, axs = plt.subplots(1, 2, figsize=(8.2, 3.3), gridspec_kw={"width_ratios": [1.15, 1]}, constrained_layout=True)
    ax = axs[0]
    x = np.arange(len(folds))
    ends = []
    for m in order:
        y = [100 * detail[m]["prospective_by_fold"][f]["hter"] for f in folds]
        ax.plot(x, y, "-o", color=p4_color(m), ms=2.5, lw=1.3 if m not in P4_BASELINE else 0.9,
                alpha=1 if m not in P4_BASELINE else 0.7)
        ends.append((y[-1], m))
    ends.sort()
    for (y, m), yy in zip(ends, p4_spread([e[0] for e in ends])):
        ax.text(x[-1] + 0.12, yy, m.upper(), color=p4_color(m), fontsize=5.8, va="center")
    ax.set_xticks(x, [f.replace(" ← ", "\n← ") for f in folds], fontsize=6)
    ax.set_xlim(-0.2, len(folds) - 0.4)
    ax.set_yscale("symlog", linthresh=10)
    ax.set_yticks([0, 2, 5, 10, 20, 50], ["0", "2", "5", "10", "20", "50"])
    ax.set_ylabel("prospektivní HTER [%]")
    ax.set_title("(a) testovaná session ← session v tréninku", fontsize=8, loc="left")
    ax = axs[1]
    y = np.arange(len(order))
    for i, m in enumerate(order):
        v = models[m]
        ax.plot([100 * v["hter_lo"], 100 * v["hter_hi"]], [i, i], color="black", lw=0.8, zorder=1)
        ax.scatter(100 * v["hter"], i, s=26, marker="D", color=p4_color(m), edgecolor="black", lw=0.5, zorder=3,
                   label="HTER (vynechaná session)" if i == 0 else None)
        ax.scatter(100 * v["prospective_hter"], i, s=18, marker="s", color=ORANGE, zorder=2,
                   label="prospektivní HTER" if i == 0 else None)
        ax.scatter(100 * v["live_hter"], i, s=18, marker="^", color=GREEN, zorder=2,
                   label="živé testy HTER" if i == 0 else None)
    ax.set_yticks(y, [P4_NAMES[m] for m in order], fontsize=6.5)
    ax.invert_yaxis()
    ax.set_xscale("symlog", linthresh=10)
    ax.set_xticks([0, 2, 5, 10, 20, 50], ["0", "2", "5", "10", "20", "50"])
    ax.set_xlabel("HTER [%] (průměr přes 1, N/2 a N − 1 registrovaných)")
    ax.set_title("(b) souhrn S01–S07 s 95% intervalem", fontsize=8, loc="left")
    ax.legend(fontsize=6, frameon=False, loc="upper center", bbox_to_anchor=(0.4, -0.16), ncol=3)
    save(fig, "prospektivne")


def fig_p4_registrace(models, detail, sizes):
    order = p4_order(models)
    modes = {sizes[0]: "1 registrované", sizes[1]: f"{sizes[1]} registrovaných (N/2)",
             sizes[2]: f"{sizes[2]} registrovaných (N − 1)"}
    cols = dict(zip(sizes, (BLUE, GREEN, ORANGE)))
    marks = dict(zip(sizes, ("o", "s", "D")))
    fig, axs = plt.subplots(1, 3, figsize=(8.2, 3.5), sharey=True, constrained_layout=True)
    panels = (("hter", "(a) HTER [%]", 52), ("tar", "(b) TAR [%]", 102), ("far_unknown", "(c) FAR neznámé [%]", 45))
    y = np.arange(len(order))
    for ax, (key, title, xmax) in zip(axs, panels):
        for k, size in enumerate(sizes):
            vals = [100 * detail[m]["by_size"][str(size)][key] for m in order]
            ax.scatter(vals, y + (k - 1) * 0.22, s=14, marker=marks[size], color=cols[size], label=modes[size], zorder=2)
        for i, m in enumerate(order):
            if m in P4_BASELINE:
                ax.axhspan(i - 0.5, i + 0.5, color="#f0f0f0", zorder=0, lw=0)
        if key == "far_unknown":
            ax.axvline(1, color="black", ls="--", lw=0.6)
        ax.set_xscale("symlog", linthresh=5 if key != "tar" else 100)
        if key == "tar":
            ax.set_xscale("linear")
            ax.set_xlim(0, xmax)
        else:
            ax.set_xticks([0, 1, 2, 5, 10, 20, 50], ["0", "1", "2", "5", "10", "20", "50"])
            ax.set_xlim(-0.1, xmax)
        ax.set_title(title, fontsize=8, loc="left")
        ax.grid(axis="x", color="#e5e5e5", lw=0.5)
    axs[0].set_yticks(y, [P4_NAMES[m] for m in order], fontsize=6.5)
    axs[0].invert_yaxis()
    axs[1].legend(fontsize=6.5, frameon=False, loc="upper center", bbox_to_anchor=(0.5, -0.1), ncol=3)
    save(fig, "registrace")


def fig_p4_vzdalenost(models, detail):
    order = p4_order(models)
    fig, axs = plt.subplots(1, 2, figsize=(8.2, 3.2), gridspec_kw={"width_ratios": [1, 1.1]}, constrained_layout=True)
    ax = axs[0]
    dists = ["100", "200", "300"]
    ends = []
    for m in order:
        yv = [100 * detail[m]["by_distance"][d]["hter"] for d in dists]
        ax.plot(range(3), yv, "-o", color=p4_color(m), ms=2.5, lw=1.3 if m not in P4_BASELINE else 0.9,
                alpha=1 if m not in P4_BASELINE else 0.7)
        ends.append((yv[-1], m))
    ends.sort()
    for (yy0, m), yy in zip(ends, p4_spread([e[0] for e in ends])):
        ax.text(2.1, yy, m.upper(), color=p4_color(m), fontsize=5.8, va="center")
    ax.set_xticks(range(3), [f"{d} cm" for d in dists])
    ax.set_xlim(-0.2, 2.5)
    ax.set_yscale("symlog", linthresh=10)
    ax.set_yticks([0, 2, 5, 10, 20, 50], ["0", "2", "5", "10", "20", "50"])
    ax.set_ylabel("HTER [%]")
    ax.set_title("(a) HTER podle vzdálenosti (S01–S07)", fontsize=8, loc="left")
    ax = axs[1]
    top = [m for m in order if m not in P4_BASELINE]
    cells = [c for c in next(iter(detail.values()))["by_fold_distance"] if c.split(" · ")[0] in ("S06", "S07")]
    grid = np.array([[100 * detail[m]["by_fold_distance"][c]["hter"] for c in cells] for m in top])
    im = ax.imshow(grid, cmap="Blues", vmin=0, vmax=10, aspect="auto")
    for i in range(grid.shape[0]):
        for j in range(grid.shape[1]):
            ax.text(j, i, f"{grid[i, j]:.1f}", ha="center", va="center", fontsize=5.8,
                    color="white" if grid[i, j] > 6 else "black")
    ax.set_xticks(range(len(cells)), [c.replace(" · ", "\n") for c in cells], fontsize=6)
    ax.set_yticks(range(len(top)), [P4_NAMES[m] for m in top], fontsize=6.5)
    ax.spines[:].set_visible(False)
    cb = fig.colorbar(im, ax=ax, pad=0.01)
    cb.set_label("HTER [%]", fontsize=7)
    ax.set_title("(b) výzkumné modely, S06 a S07 podle vzdálenosti", fontsize=8, loc="left")
    save(fig, "vzdalenost")


def p4_summary(run, models, detail):
    print("progress 4 run", run["_id"], "sessions", run["sessions"], "sizes", run["protocol"]["sizes"])
    for m in p4_order(models):
        v = models[m]
        bs = " ".join(f"{k}:{100 * x['hter']:.1f}/{100 * x['far_unknown']:.1f}" for k, x in detail[m]["by_size"].items())
        print(f"{m:4} hter {100 * v['hter']:.1f} prosp {100 * v['prospective_hter']:.1f} live {100 * v['live_hter']:.1f} "
              f"far {100 * v['far_unknown']:.2f} att {100 * v['far_attacker']:.2f} meets {v['meets']} | {bs}")


if __name__ == "__main__" and ARGS.progress >= 4:
    RUN4, MODELS4, DETAIL4 = p4_last()
    fig_p4_data(RUN4)
    fig_p4_vyvoj(p4_runs())
    fig_p4_prospektivne(MODELS4, DETAIL4)
    fig_p4_registrace(MODELS4, DETAIL4, RUN4["protocol"]["sizes"])
    fig_p4_vzdalenost(MODELS4, DETAIL4)
    p4_summary(RUN4, MODELS4, DETAIL4)
