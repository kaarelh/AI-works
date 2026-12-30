"""Check the local proof serially with Lean 4.32.0 and prebuilt mathlib.

Default: inspect the order without invoking Lean. Use --build to compile.
A cache root supplies only the toolchain and third-party packages.
"""
from pathlib import Path
import argparse
import fcntl
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
MAC = sys.platform == "darwin"


def proof_order(roots):
    seen = set()
    order = []

    def visit(module):
        if module in seen:
            return
        seen.add(module)
        source = Path(*module.split(".")).with_suffix(".lean")
        for name in re.findall(r"^(?:public )?(?:meta )?import (?:all )?(Paulsen(?:\.\w+)*)\s*$",
                               (ROOT / source).read_text(), re.M):
            visit(name)
        order.append(source)

    for module in roots or ["Dec23Audit"]:
        visit("Paulsen.Dec23." + module if "." not in module and module != "Dec23Audit" else module)
    if roots:
        return order
    expected = set((ROOT / "verification/modules.txt").read_text().splitlines())
    if seen != expected:
        sys.exit(f"Source inventory changed: {sorted(seen ^ expected)}")
    return order


def memory():
    vm = subprocess.check_output(["/usr/bin/vm_stat"], text=True, timeout=5)
    page = int(re.search(r"page size of (\d+)", vm)[1]) / 1048576
    swap = int(re.search(r"Swapouts:\s*(\d+)", vm)[1]) * page
    compressed = int(re.search(r"Pages occupied by compressor:\s*(\d+)", vm)[1]) * page
    pressure = subprocess.check_output(["/usr/bin/memory_pressure", "-Q"], text=True, timeout=5)
    percent = int(re.search(r"free percentage:\s*(\d+)%", pressure)[1])
    return swap, compressed, percent


def check(source, lean, env, baseline, obj):
    obj.parent.mkdir(parents=True, exist_ok=True)
    command = [lean, "-j", "1", "-DElab.async=false", "-o", str(obj), str(source)]
    if MAC:
        if os.uname().machine == "arm64" or lean.endswith("darwin_aarch64/bin/lean"):
            command[:0] = ["/usr/bin/arch", "-arm64"]
        command[:0] = ["/usr/sbin/taskpolicy", "-c", "utility"]
        swap, compressed, pct = memory()
        for _ in range(24):
            if compressed < 3630 and pct > 28 and swap - baseline < 256:
                break
            time.sleep(2.5)
            swap, compressed, pct = memory()
        else:
            sys.exit(f"Paused for memory. {compressed:.0f} MiB compressed, {pct}% available, {swap-baseline:.0f} MiB swapped.")
    print("Checking", source, flush=True)
    start = time.monotonic()
    proc = subprocess.Popen(command, cwd=ROOT, env=env)
    try:
        while proc.poll() is None:
            time.sleep(0.5)
            if proc.poll() is not None:
                break
            if not MAC:
                continue
            swap, compressed, pct = memory()
            delta = swap - baseline
            if (pct <= 25 or compressed >= 4096 or delta >= 256 or
                    (compressed >= 3584 and delta >= 128)):
                sys.exit(f"Paused during {source}. {compressed:.0f} MiB compressed, {pct}% available, {delta:.0f} MiB swapped.")
            if time.monotonic() - start >= (180 if source.stem == "Dec23Audit" else 90):
                sys.exit("Time limit reached. Stopping the current check.")
        if proc.returncode:
            sys.exit(proc.returncode)
        if not obj.is_file():
            sys.exit("Lean did not produce " + str(obj))
        print(f"Passed {source} in {time.monotonic()-start:.1f}s", flush=True)
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=3)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", action="store_true")
    parser.add_argument("--cache-root", type=Path, default=ROOT,
                        help="Lean project containing .lake/packages and optional Apple Silicon Lean")
    parser.add_argument("--resume", action="store_true", help="Reuse unchanged modules from an interrupted serial check")
    parser.add_argument("--build-dir", type=Path, default=ROOT / ".lake" / "serial",
                        help="Dedicated serial output directory")
    parser.add_argument("modules", nargs="*")
    args = parser.parse_args()
    out = args.build_dir.resolve()
    order = proof_order(args.modules)
    if not args.build:
        print(*order, sep="\n")
        return
    cache = args.cache_root.resolve() / ".lake"
    native = cache / "toolchains/lean-4.32.0-darwin_aarch64/bin/lean"
    lean = str(native) if MAC and native.exists() else shutil.which("lean")
    deps = json.loads((ROOT / "lake-manifest.json").read_text())["packages"]
    libs = [cache / "packages" / dep["name"] / ".lake/build/lib/lean" for dep in deps]
    libs = [lib for lib in libs if lib.is_dir()]
    if any((lib / "Paulsen").exists() for lib in libs):
        sys.exit("Unexpected Paulsen objects in the dependency cache.")
    if not lean or not any(p.parts[-5] == "mathlib" for p in libs):
        sys.exit("Provide Lean 4.32.0 and the mathlib build cache first.")
    env = dict(os.environ, LEAN_NUM_THREADS="1",
               LEAN_PATH=os.pathsep.join(map(str, [out, *libs])))
    out.mkdir(parents=True, exist_ok=True)
    lockpath = out / "build.lock"
    with lockpath.open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        version = subprocess.check_output([lean, "--version"], cwd=ROOT, env=env, text=True)
        if MAC and native.exists() and "arm64" not in version:
            sys.exit("Expected the native Apple Silicon Lean toolchain.")
        if "version 4.32.0," not in version:
            sys.exit("Expected Lean 4.32.0, found " + version)
        print(version.strip(), flush=True)
        print('Lean -j 1 -DElab.async=false, one module at a time', flush=True)
        stamp = hashlib.sha256((version + (ROOT / "lake-manifest.json").read_text()).encode()).digest()
        signatures = {}
        baseline = memory()[0] if MAC else 0
        for source in order:
            obj = out / source.with_suffix(".olean")
            inputs = [ROOT / source] + [
                out / Path(*name.split(".")).with_suffix(".olean")
                for name in re.findall(r"^(?:public )?(?:meta )?import (?:all )?(Paulsen(?:\.\w+)*)\s*$",
                                       (ROOT / source).read_text(), re.M)]
            digest = hashlib.sha256(stamp + (ROOT / source).read_bytes())
            for imported in inputs[1:]:
                digest.update(signatures[imported])
            signatures[obj] = digest.digest()
            ok = obj.with_suffix(".checked")
            if (args.resume and source.stem != "Dec23Audit" and obj.is_file()
                    and ok.exists() and ok.read_text() == digest.hexdigest()
                    and obj.stat().st_mtime_ns > max(p.stat().st_mtime_ns for p in inputs)):
                continue
            if ok.exists():
                ok.unlink()
            check(source, lean, env, baseline, obj)
            ok.write_text(digest.hexdigest())

        print("Selected modules passed." if args.modules else "All modules and the axiom audit passed.")


if __name__ == "__main__":
    main()
