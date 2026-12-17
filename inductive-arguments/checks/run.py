"""Run the included finite examples. Assertions should be enabled."""
from pathlib import Path
import subprocess
import sys

PROGRAMS = [
    "paired", "replay", "exact_checks", "divisors", "meet", "refresh",
    "conditioning", "reserves", "check", "check_transport", "check_example",
    "minimaltrace", "verifytests", "mixture_demo",
]

if __name__ == "__main__":
    if not __debug__:
        sys.exit("Please enable Python assertions.")
    directory = Path(__file__).resolve().parent
    for program in PROGRAMS:
        print("\n>>> " + program + ".py", flush=True)
        subprocess.run([sys.executable, '-B', program + ".py"], cwd=directory, check=True)
