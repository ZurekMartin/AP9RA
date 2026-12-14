import json
from pathlib import Path

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from matplotlib.colors import LinearSegmentedColormap

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DATA = ROOT / "rffp_data"
MODELS_DIR = ROOT / "rffp_data_work" / "_models"
FREEZE = MODELS_DIR / "freeze_20261213T221619"
TEST = MODELS_DIR / "test_S08_20261213-223202"
OUT = HERE / "obrazky"
SHOTS = HERE / "screenshots"

ORANGE, BLUE, GREY, DARK, GREEN, LIGHT = "#f57800", "#1f6fb2", "#9a9a9a", "#333333", "#3a8f5c", "#f3f3f3"
DEVICES = [f"D{i:02d}" for i in range(13)]
SESSIONS = [f"S{i:02d}" for i in range(1, 9)]
MODEL_NAMES = {
    "parzen_lda": "fúze Parzen + LDA úhel",
    "plda_parzen": "fúze PLDA + Parzen",
    "parzen": "Parzen PNN",
    "plda": "PLDA",
    "lda_cosine": "LDA + kosinus",
    "extra_trees": "Extra Trees + LDA",
    "rf": "Random Forest",
    "knn": "kNN",
    "svm": "SVM (RBF)",
    "iforest": "Isolation Forest",
}
BASELINES = {"rf", "knn", "svm", "iforest"}

plt.rcParams.update({
    "font.family": "Arial",
    "font.size": 8.5,
    "axes.spines.top": False,
    "axes.spines.right": False,
    "axes.edgecolor": "#777777",
    "axes.grid": True,
    "grid.color": "#e4e4e4",
    "grid.linewidth": 0.6,
    "axes.axisbelow": True,
    "legend.frameon": False,
    "svg.fonttype": "none",
    "svg.hashsalt": "rffp",
    "axes.formatter.use_locale": False,
})


def comma(value, digits=1):
    return f"{value:.{digits}f}".replace(".", ",")


def comma_axis(axis, digits=0):
    axis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: comma(v, digits)))


def save(fig, name):
    fig.savefig(OUT / f"{name}.svg", bbox_inches="tight", metadata={"Date": None})
    plt.close(fig)


def load_presses():
    frames = [pd.read_csv(FREEZE / "vyvoj_stisky.csv"), pd.read_csv(TEST / "stisky.csv")]
    presses = pd.concat(frames, ignore_index=True)
    presses["ok"] = presses.accepted.astype(str) == "True"
    presses["time"] = pd.to_datetime(presses.time, format="ISO8601")
    return presses


def load_scores(path):
    columns = ["session", "zařízení", "vzdálenost [cm]", "držení", "uznán", "N", "osa", "model", "konfigurace",
               "rotace", "scénář", "důvěryhodné"]
    scores = pd.read_csv(path, usecols=columns, dtype={"scénář": str}, low_memory=False)
    scores["ok"] = scores["uznán"].astype(str) == "True"
    scores["accept"] = scores["důvěryhodné"].astype(str) == "True"
    pairs = scores[["zařízení", "scénář"]].drop_duplicates()
    pairs["own"] = [d in c.split("+") for d, c in zip(pairs["zařízení"], pairs["scénář"])]
    return scores.merge(pairs, on=["zařízení", "scénář"], how="left")


def category(device):
    return {"D00": "originál", "D11": "Flipper", "D12": "Flipper"}.get(device, "klíček")


def rates(scores, extra=()):
    base = ["model", "N", "osa", "konfigurace", *extra]
    cell = base + ["session", "scénář", "rotace"]
    valid = scores[scores.ok]
    own = valid[valid.own].groupby(cell, dropna=False).accept.mean()
    frr = (1 - own).groupby(level=base, dropna=False).mean()
    others = valid[~valid.own].assign(cat=lambda f: f["zařízení"].map(category))
    far = others.groupby(cell + ["cat"], dropna=False).accept.mean().groupby(level=base + ["cat"], dropna=False).mean()
    return pd.DataFrame({"frr": frr * 100, "far_max": far.groupby(level=base, dropna=False).max() * 100})


def summary_tables(presses):
    rows = []
    for session in SESSIONS:
        info = json.loads((DATA / session / "_session.json").read_text())
        part = presses[presses.session == session]
        rows.append({
            "session": session,
            "datum": part.time.min().tz_convert("Europe/Prague").strftime("%d. %m."),
            "teplota": info.get("temperature_c", part.temperature_c.median()),
            "vzdalenosti": "/".join(str(int(d)) for d in sorted(part.distance_cm.unique())),
            "uznane": int(part.ok.sum()),
            "neuznane": int((~part.ok).sum()),
            "vyrazene_zaznamy": len(info.get("discarded", [])),
        })
    table = pd.DataFrame(rows)
    print(table.to_string(index=False))
    print("uznané celkem", int(presses.ok.sum()), "neuznané", int((~presses.ok).sum()),
          "vyřazené záznamy", int(table.vyrazene_zaznamy.sum()))
    print(presses[~presses.ok].reason.value_counts().to_string())
    for device in DEVICES:
        print(device, int(presses[presses.ok & (presses.device == device)].shape[0]))


def figure_map(presses):
    valid = presses[presses.ok]
    columns = ["cfo_khz", "te_bit_us"]
    grouped = valid.groupby("device")[columns]
    low, mid, high = grouped.quantile(0.05), grouped.median(), grouped.quantile(0.95)
    clones = list(mid.loc[DEVICES[1:11]].sort_values("cfo_khz", ascending=False).index)
    order = ["D00", *clones, "D11", "D12"]
    labels = [d + {"D00": " (originál)", "D11": " (Flipper Read)", "D12": " (Flipper RAW)"}.get(d, "")
              for d in order]
    colors = [{"D00": ORANGE, "D11": GREEN, "D12": GREEN}.get(d, BLUE) for d in order]
    y = np.arange(len(order))
    fig, axes = plt.subplots(1, 2, figsize=(6.1, 3.6), sharey=True)
    titles = ["(a) CFO vůči 433,92 MHz [kHz]", "(b) bitový interval [µs]"]
    for ax, column, title in zip(axes, columns, titles):
        ax.hlines(y, low.loc[order, column], high.loc[order, column], color=colors, linewidth=3.5, alpha=0.4)
        ax.scatter(mid.loc[order, column], y, c=colors, s=30, edgecolors="white", linewidths=0.8, zorder=3)
        ax.set_title(title, fontsize=8.5)
        ax.tick_params(axis="y", length=0)
        ax.grid(False, axis="y")
        for boundary in [0.5, len(order) - 2.5]:
            ax.axhline(boundary, color="#bbbbbb", linewidth=0.8)
    axes[0].set_yticks(y, labels)
    axes[0].invert_yaxis()
    fig.tight_layout(w_pad=1.5)
    save(fig, "mapa")
    print(pd.concat({"p5": low, "median": mid, "p95": high}, axis=1).loc[order].round(1).to_string())


def figure_drift(presses):
    valid = presses[presses.ok]
    median = valid.pivot_table(index="device", columns="session", values="cfo_khz", aggfunc="median")
    median = median.reindex(DEVICES[:12])
    delta = median.sub(median["S01"], axis=0)
    print(median.round(2).to_string())
    print(delta.round(1).to_string())
    spread = valid.groupby(["device", "session"]).cfo_khz.quantile([0.05, 0.95]).unstack()
    print((spread[0.95] - spread[0.05]).groupby("device").median().round(2).to_string())
    fig, axes = plt.subplots(3, 4, figsize=(6.1, 4.1), sharex=True, sharey=True)
    x = np.arange(len(delta.columns))
    for ax, (device, row) in zip(axes.flat, delta.iterrows()):
        color = {"D00": ORANGE, "D11": GREEN}.get(device, BLUE)
        ax.axhline(0, color="#999999", linewidth=0.8)
        ax.axvline(6.5, color="#bbbbbb", linewidth=0.8, linestyle=":")
        ax.plot(x[:7], row.values[:7], color=color, linewidth=1.6, marker="o", markersize=3)
        ax.plot(x[6:], row.values[6:], color=color, linewidth=1.0, linestyle="--")
        ax.plot(x[7:], row.values[7:], color=color, marker="o", markersize=3, linestyle="none")
        value = row["S07"]
        text = "0" if abs(value) < 0.5 else f"{value:+.0f}".replace("-", "−")
        ax.annotate(text, (6, value), xytext=(0, 5 if value >= 0 else -10), textcoords="offset points",
                    ha="center", fontsize=7.5, color=DARK)
        ax.set_title(device + {"D00": " (originál)", "D11": " (Flipper)"}.get(device, ""), fontsize=8.5, pad=3)
        ax.set_xticks([0, 3, 7], [delta.columns[i] for i in [0, 3, 7]], fontsize=7.5)
        ax.tick_params(length=0, labelsize=7.5)
        ax.grid(False, axis="x")
    axes[0, 0].set_ylim(-29, 14)
    axes[0, 0].yaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f"{v:.0f}".replace("-", "−")))
    fig.supylabel("posun mediánu CFO proti S01 [kHz]", fontsize=8.5)
    fig.tight_layout(h_pad=0.8, w_pad=0.6)
    save(fig, "drift")


def figure_features(presses):
    names = {
        "te_bit_us": "bitový interval", "te_short_us": "krátký pulz", "f_drift_khz": "posun kmitočtu v pulzu",
        "cfo_khz": "nosný kmitočet (CFO)", "droop": "pokles amplitudy v pulzu",
        "f_settle_khz": "ustálení kmitočtu", "cfo_duty_khz": "rozdíl CFO krátký/dlouhý pulz",
        "cfo_jitter_khz": "rozptyl CFO mezi pulzy",
    }
    valid = presses[presses.ok & presses.device.isin(DEVICES[1:11])]
    rows = []
    for key, label in names.items():
        groups = valid.groupby(["device", "session"])[key]
        between = valid.groupby("device")[key].median().std()
        within = groups.std().median()
        session = groups.median().groupby("device").std().median()
        rows.append((label, between / within, between / session))
    table = pd.DataFrame(rows, columns=["label", "within", "session"]).sort_values("session")
    print(table.round(2).to_string(index=False))
    y = np.arange(len(table))
    fig, ax = plt.subplots(figsize=(6.1, 2.9))
    ax.hlines(y, table[["within", "session"]].min(axis=1), table[["within", "session"]].max(axis=1), color="#cccccc")
    ax.scatter(table.within, y, color=BLUE, s=30, label="proti kolísání uvnitř session", zorder=3)
    ax.scatter(table.session, y, color=ORANGE, s=30, label="proti posunu mezi session", zorder=3)
    ax.axvline(1, color=DARK, linewidth=0.8, linestyle="--")
    ax.set_xscale("log")
    ax.set_xticks([0.3, 1, 3, 10, 30], ["0,3", "1", "3", "10", "30"])
    ax.set_yticks(y, table.label)
    ax.set_xlabel("kolikrát je rozdíl mezi klíčky větší než kolísání jednoho klíčku")
    ax.legend(loc="lower right", fontsize=8)
    save(fig, "priznaky")


def figure_conditions(presses):
    part = presses[presses.session.isin(["S06", "S07", "S08"])]
    valid = part[part.ok]
    distances = [100, 200, 300]
    holds = [("leva", "levá ruka", BLUE), ("prava", "pravá ruka", ORANGE)]
    fig, (left, right) = plt.subplots(1, 2, figsize=(6.1, 2.6), gridspec_kw={"width_ratios": [1.5, 1]})
    x = np.arange(len(distances))
    for i, (key, label, color) in enumerate(holds):
        data = [valid[(valid.distance_cm == d) & (valid.hold == key)].snr_db.dropna() for d in distances]
        position = x + (i - 0.5) * 0.28
        left.vlines(position, [v.quantile(0.05) for v in data], [v.quantile(0.95) for v in data], color=color,
                    linewidth=3.5, alpha=0.4)
        left.scatter(position, [v.median() for v in data], color=color, s=30, edgecolors="white", linewidths=0.8,
                     zorder=3, label=label)
        print(label, "SNR medián", [round(float(v.median()), 1) for v in data])
    left.set_ylim(0, 50)
    left.legend(loc="upper right", fontsize=8, handletextpad=0.2)
    share = part.groupby(["distance_cm"]).ok.agg(lambda s: 100 * (1 - s.mean()))
    print(part.groupby(["session", "distance_cm"]).ok.agg(lambda s: round(100 * (1 - s.mean()), 1)).unstack())
    print("neuznané dle vzdálenosti", share.round(1).to_dict())
    print(part[~part.ok].groupby("distance_cm").reason.value_counts().to_string())
    right.bar(x, share.reindex(distances), color=GREY, width=0.5)
    for i, value in enumerate(share.reindex(distances)):
        right.text(i, value + 0.3, f"{comma(value)} %", ha="center", fontsize=7.5, color=DARK)
    right.set_ylim(0, share.max() * 1.2)
    for ax, title in [(left, "(a) SNR [dB]"), (right, "(b) neuznané stisky [%]")]:
        ax.set_title(title, fontsize=8.5)
        ax.set_xticks(x, [f"{d} cm" for d in distances])
        ax.set_xlim(-0.5, 2.5)
        ax.tick_params(length=0)
        ax.grid(False, axis="x")
    fig.tight_layout(w_pad=2)
    save(fig, "podminky")
    for feature in ["cfo_khz", "te_bit_us", "f_drift_khz", "snr_db"]:
        for column, base in [("distance_cm", 100), ("hold", "leva")]:
            pivot = valid[valid.hold.isin(["leva", "prava"])].pivot_table(
                index=["session", "device"], columns=column, values=feature, aggfunc="median").dropna()
            diff = pivot.sub(pivot[base], axis=0)
            print(feature, column, "medián rozdílu", diff.median().round(3).to_dict(), "medián |rozdílu|",
                  diff.abs().median().round(3).to_dict())


def table_flipper(presses):
    part = presses[presses.ok & (presses.session == "S08") & presses.device.isin(["D00", "D11", "D12"])]
    columns = ["cfo_khz", "te_bit_us", "te_short_us", "f_drift_khz", "droop", "f_settle_khz", "rise_us", "snr_db"]
    print(part.groupby("device")[columns].agg(["median", "std", "count"]).T.round(4).to_string())
    original = presses[presses.ok & (presses.device == "D00")].cfo_khz
    print("D00 CFO min/medián/max", round(original.min(), 1), round(original.median(), 1), round(original.max(), 1))


def test_results():
    results = pd.DataFrame(json.loads((TEST / "test.json").read_text())["results"])
    for column in ["frr_accepted", "far_max", "far_upper", "eer"]:
        results[column] *= 100
    return results


def figure_results(results):
    part = results[(results.config == "rotace") & (results.axis == "RF")]
    print(results.drop(columns=["frr", "cells", "expected"]).round(2).to_string(index=False))
    fig, axes = plt.subplots(1, 2, figsize=(6.1, 3.4), sharey=True)
    order = list(part[part.n == 1].sort_values("far_max").model)
    y = np.arange(len(order))
    for ax, n, title in zip(axes, [1, 3], ["(a) 1 registrovaný klíček [%]", "(b) 3 registrované klíčky [%]"]):
        rows = part[part.n == n].set_index("model").reindex(order)
        colors = [GREY if m in BASELINES else BLUE for m in order]
        ax.hlines(y, 0, rows.far_max, color=colors, linewidth=3.5, alpha=0.4)
        ax.scatter(rows.far_max, y, c=colors, s=30, edgecolors="white", linewidths=0.8, zorder=3)
        ax.scatter(rows.frr_accepted, y, c=ORANGE, marker="D", s=18, edgecolors="white", linewidths=0.6, zorder=4)
        for i, value in enumerate(rows.far_max):
            ax.text(max(value, rows.frr_accepted.iloc[i]) + 2.2, i, comma(value), va="center", fontsize=7.5,
                    color=DARK)
        ax.set_title(title, fontsize=8.5)
        ax.set_xlim(0, 90)
        ax.set_xticks([0, 20, 40, 60, 80])
        ax.tick_params(length=0)
        ax.grid(False, axis="y")
    axes[0].set_yticks(y, [MODEL_NAMES[m] for m in order])
    axes[0].invert_yaxis()
    handles = [plt.Line2D([], [], color=c, marker=m, linestyle="none", markersize=s_)
               for c, m, s_ in [(BLUE, "o", 5.5), (GREY, "o", 5.5), (ORANGE, "D", 4.5)]]
    fig.legend(handles, ["max FAR, další modely", "max FAR, srovnávací modely", "FRR"], loc="upper center",
               ncol=3, fontsize=8, bbox_to_anchor=(0.55, 1.06))
    fig.tight_layout(w_pad=1.5)
    save(fig, "vysledky")


def figure_development(development, test):
    per = rates(development)
    print("kontrola vývoj (součet foldů):")
    print(per.loc[(slice(None), 1, "RF", "vyvoj"), :].round(2).to_string())
    by_session = []
    for session, part in development.groupby("session"):
        table = rates(part)
        table["session"] = session
        by_session.append(table.reset_index())
    table = rates(test[test.konfigurace == "rotace"])
    table["session"] = "S08"
    by_session.append(table.reset_index())
    table = pd.concat(by_session, ignore_index=True)
    part = table[(table.N == 1) & (table.osa == "RF")]
    for column in ["frr", "far_max"]:
        print(column)
        print(part.pivot_table(index="model", columns="session", values=column).round(1).to_string())
    print("N = 3 far_max")
    print(table[(table.N == 3) & (table.osa == "RF")].pivot_table(
        index="model", columns="session", values="far_max").round(1).to_string())
    chosen = ["parzen", "parzen_lda", "plda", "rf", "svm", "iforest"]
    sessions = ["S04", "S05", "S06", "S07", "S08"]
    fig, axes = plt.subplots(2, 3, figsize=(6.1, 3.8), sharex=True, sharey=True)
    x = np.arange(len(sessions))
    for ax, model in zip(axes.flat, chosen):
        values = part[part.model == model].set_index("session").reindex(sessions)
        color = GREY if model in BASELINES else BLUE
        for column, shade, marker, size in [("far_max", color, "o", 3.5), ("frr", ORANGE, "D", 3)]:
            series = values[column].values
            ax.plot(x[:4], series[:4], color=shade, linewidth=1.6, marker=marker, markersize=size)
            ax.plot(x[3:], series[3:], color=shade, linewidth=1.0, linestyle="--")
            ax.plot(x[4:], series[4:], color=shade, marker=marker, markersize=size, linestyle="none")
        far, frr = values.far_max.iloc[-1], values.frr.iloc[-1]
        ax.annotate(comma(far), (4, far), xytext=(0, 5 if far >= frr else -11), textcoords="offset points",
                    ha="center", fontsize=7.5, color=DARK)
        ax.axvline(3.5, color="#bbbbbb", linewidth=0.8, linestyle=":")
        ax.set_title(MODEL_NAMES[model], fontsize=8.5, pad=3)
        ax.set_xticks(x, sessions, fontsize=7.5)
        ax.set_xlim(-0.3, 4.4)
        ax.tick_params(length=0, labelsize=7.5)
        ax.grid(False, axis="x")
    axes[0, 0].set_ylim(-9, 58)
    axes[0, 0].set_yticks([0, 10, 20, 30, 40, 50])
    handles = [plt.Line2D([], [], color=c, marker=m, markersize=s_) for c, m, s_ in
               [(BLUE, "o", 4), (GREY, "o", 4), (ORANGE, "D", 3.5)]]
    fig.legend(handles, ["max FAR, další modely", "max FAR, srovnávací modely", "FRR"], loc="upper center",
               ncol=3, fontsize=8, bbox_to_anchor=(0.53, 1.05))
    fig.supylabel("chybovost [%]", fontsize=8.5)
    fig.tight_layout(h_pad=0.8, w_pad=0.8)
    save(fig, "vyvoj")
    return table


def flipper_and_pairs(test, results):
    part = test[test.ok & (test.N == 1) & (test.konfigurace == "nasazení") & test["zařízení"].isin(["D11", "D12"])
                & ~test.own]
    share = part.groupby(["model", "osa", "zařízení"]).accept.mean().unstack([1, 2]) * 100
    print("Flipper přijetí N=1 nasazení")
    print(share.round(1).to_string())
    pooled = test[test.ok & (test.konfigurace == "rotace") & (test.N == 1) & (test.osa == "RF")
                  & (test.model == "parzen_lda")]
    devices = DEVICES[:11]
    matrix = pooled.groupby(["scénář", "zařízení"]).accept.mean().unstack().reindex(index=devices, columns=devices)
    matrix *= 100
    print(matrix.round(0).to_string())
    off = matrix.mask(np.eye(len(devices), dtype=bool))
    fig, ax = plt.subplots(figsize=(5.0, 3.9))
    ax.imshow(np.where(np.eye(len(devices), dtype=bool), 1.0, np.nan), cmap=LinearSegmentedColormap.from_list("own", [GREY, GREY]),
              alpha=0.35, aspect="auto")
    ax.imshow(off.values, cmap=LinearSegmentedColormap.from_list("rffp", ["#ffffff", BLUE]), vmin=0, vmax=100,
              aspect="auto")
    for (i, j), value in np.ndenumerate(matrix.values):
        if value == value and (value >= 0.5 or i == j):
            ax.text(j, i, f"{value:.0f}", ha="center", va="center", fontsize=7.5,
                    color="white" if i != j and value > 60 else DARK)
    ax.set_xticks(range(11), devices, fontsize=7.5)
    ax.set_yticks(range(11), devices, fontsize=7.5)
    ax.set_xticks(np.arange(12) - 0.5, minor=True)
    ax.set_yticks(np.arange(12) - 0.5, minor=True)
    ax.grid(False, which="major")
    ax.grid(True, which="minor", color="#e4e4e4", linewidth=0.6)
    ax.set_xlabel("kdo vysílal")
    ax.set_ylabel("za koho se klíček ověřuje")
    ax.tick_params(length=0, which="both")
    for spine in ax.spines.values():
        spine.set_visible(False)
    handles = [plt.Rectangle((0, 0), 1, 1, color=GREY, alpha=0.35), plt.Rectangle((0, 0), 1, 1, color=BLUE)]
    ax.legend(handles, ["přijatý vlastní klíček [%]", "přijatý cizí klíček [%]"], loc="lower center",
              bbox_to_anchor=(0.5, 1.0), ncol=2, fontsize=8)
    save(fig, "zameny")
    wrong = test[test.ok & (test.N == 1) & (test.osa == "RF") & (test.konfigurace == "rotace") & test.own
                 & (test.model == "parzen_lda")]
    print("FRR dle vzdálenosti", (100 * (1 - wrong.groupby("vzdálenost [cm]").accept.mean())).round(1).to_dict())
    print("FRR dle ruky", (100 * (1 - wrong.groupby("držení").accept.mean())).round(1).to_dict())


def placeholders():
    for name, label in [("mereni", "záložka Měření"), ("modely", "záložka Modely")]:
        path = SHOTS / f"{name}.png"
        if path.exists():
            continue
        fig = plt.figure(figsize=(8, 4.2), facecolor=LIGHT)
        fig.text(0.5, 0.55, f"Screenshot: {label}", ha="center", va="center", fontsize=18, color="#666666")
        fig.text(0.5, 0.43, f"nahraďte soubor screenshots/{name}.png", ha="center", va="center", fontsize=11,
                 color="#888888")
        fig.savefig(path, dpi=150, facecolor=LIGHT)
        plt.close(fig)


def main():
    OUT.mkdir(exist_ok=True)
    SHOTS.mkdir(exist_ok=True)
    presses = load_presses()
    summary_tables(presses)
    figure_map(presses)
    figure_drift(presses)
    figure_features(presses)
    figure_conditions(presses)
    table_flipper(presses)
    results = test_results()
    figure_results(results)
    development = load_scores(FREEZE / "vyvoj_skore.csv.gz")
    test = load_scores(TEST / "skore.csv.gz")
    check = rates(test)
    for row in results.itertuples():
        mine = check.loc[(row.model, row.n, row.axis, row.config)]
        assert abs(mine.frr - row.frr_accepted) < 0.01, (row.model, row.n, row.axis, row.config, mine.frr,
                                                         row.frr_accepted)
        assert abs(mine.far_max - row.far_max) < 0.01, (row.model, row.n, row.axis, row.config, mine.far_max,
                                                        row.far_max)
    print("metriky S08 souhlasí s aplikací:", len(results), "řádků")
    figure_development(development, test)
    flipper_and_pairs(test, results)
    placeholders()


if __name__ == "__main__":
    main()
