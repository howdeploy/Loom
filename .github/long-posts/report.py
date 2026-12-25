import json
from pathlib import Path
from statistics import median
import subprocess
import sys


def series(values):
    values = sorted(values)
    return [round(x, 4) for x in [median(values), values[int(0.95 * len(values)) - 1], max(values), sum(values)]]


def run(exe, result, scene, frames):
    print("running", result, flush=True)
    subprocess.run([exe, "--bench", scene, "--frames", str(frames), "--json", result], timeout=110, check=True)
    doc = json.loads(result.read_text())
    assert len(doc["frameMs"]) == frames and doc["frames"] == frames
    assert doc["painted"] > 0
    return doc


def analyze(doc):
    stages = doc["stages"]
    names = stages["names"]
    cpu = stages["cpuMs"]
    assert len(cpu) == len(doc["frameMs"])
    print("frames", doc["frames"], "painted", doc["painted"], "peak MB", doc["peakMegabytes"])
    print("p50 p95 max total, ms")
    print("frame", *series(doc["frameMs"]))
    print("main", *series(list(map(sum, cpu))))
    for idx, stage in enumerate(names):
        summary = series([frame[idx] for frame in cpu])
        if summary[-1] > 0.1:
            print(stage, *summary)
    print("slow frames, times in ms")
    for idx in sorted(range(len(cpu)), key=lambda n: doc["frameMs"][n], reverse=True)[:11]:
        print(idx, round(doc["frameMs"][idx], 4), {k:v for k,v in zip(names,cpu[idx]) if v > 0.025})


if __name__ == "__main__":
    exe, out = sys.argv[1:]
    out = Path(out)
    out.mkdir(exist_ok=True)
    for count, scene in [(12, "chat-rich-text"), (240, "chat-rich-text"), (240, "chat-rich-text"),
                         (240, "chat-rich-text"), (120, "chat-fling-live")]:
        result = out / f"{scene}-{len(list(out.glob('*.json')))}.json"
        doc = run(exe, result, scene, count)
        print(doc.get("graphics"), doc["window"])
        analyze(doc)
