"""Measure the initial MP4 byte range for a shared playback cache, without uploading anything."""

import argparse
import json
import math
from pathlib import Path
import subprocess


def media_digest(data, seconds):
    # A pipe models progressive input. Compare actual decoded audio and frames.
    result = subprocess.run([
        "ffmpeg", "-v", "error", "-threads", "1", "-xerror", "-i", "pipe:0", "-map", "0:v:0", "-map", "0:a:0",
        "-t", str(seconds), "-f", "hash", "-hash", "sha256", "-",
    ], input=data, capture_output=True)
    if result.returncode or result.stderr or not result.stdout.startswith(b"SHA256="):
        return None
    return result.stdout


def measure(path, seconds=2, block=128 * 1024):
    if not math.isfinite(seconds) or seconds <= 0 or block <= 0:
        raise ValueError("Invalid startup interval or block size")
    data = path.read_bytes()
    if not 0 < data.find(b"moov") < data.find(b"mdat"):
        raise ValueError(f"{path}: export MP4 with +faststart")
    info = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_entries",
        "packet=pos,size,pts_time:stream=duration,codec_type", "-of", "json", str(path),
    ]))
    streams = info["streams"]
    if sorted(s["codec_type"] for s in streams) != ["audio", "video"]:
        raise ValueError(f"{path}: expected one video and one audio track")
    if min(float(s["duration"]) for s in streams) < seconds:
        raise ValueError(f"{path}: media shorter than requested startup interval")
    minimum = max(int(p["pos"]) + int(p["size"]) for p in info["packets"]
                  if float(p["pts_time"]) < seconds)
    full = media_digest(data, seconds)
    if full is None:
        raise ValueError(f"{path}: source cannot be decoded progressively")
    end = min(len(data), math.ceil(minimum / block) * block)
    # Verify up to a complete packet within each block. Bytes belonging to
    # the next packet remain in the cache until the following range arrives.
    ends = [int(p["pos"]) + int(p["size"]) for p in info["packets"]]
    while end < len(data):
        complete = max(pos for pos in ends if pos <= end)
        if media_digest(data[:complete], seconds) == full:
            break
        end = min(len(data), end + block)
    return {"file": path.name, "bytes": len(data), "startupSeconds": seconds,
            "packetEndBytes": minimum, "startupBytes": end,
            "range": f"bytes=0-{end - 1}", "wholeFileRequired": end == len(data)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("media", type=Path, nargs="+")
    parser.add_argument("--seconds", type=float, default=2)
    args = parser.parse_args()
    print(json.dumps([measure(p, args.seconds) for p in args.media], indent=2))
