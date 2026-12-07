"""Rename ProjectN folders to descriptive names and fix every reference.

Run from the repository root:   python rename_folders.py
Uses `git mv` (history is kept) and rewrites text references in tracked files.
"""
import re, subprocess, sys, os

NAMES = {
    1:  "01_logic_gates",
    2:  "02_alu",
    3:  "03_registers_memory",
    4:  "04_decoder_immgen",
    5:  "05_control_unit",
    6:  "06_memory_system",
    7:  "07_branch_nextpc",
    8:  "08_cpu_single_cycle",
    9:  "09_assembler_programs",
    10: "10_computer_io",
    11: "11_cpu_pipeline",
}

def git(*a):
    return subprocess.run(["git", *a], check=True, capture_output=True, text=True).stdout

if not os.path.isdir(".git"):
    sys.exit("Run this from the repository root (the folder that contains .git).")
if git("status", "--porcelain").strip():
    sys.exit("Working tree is not clean. Commit or stash your changes first.")

# 1. rename folders with git mv
for n, new in NAMES.items():
    old = f"Project{n}"
    if os.path.isdir(old):
        git("mv", old, new)
        print(f"renamed {old} -> {new}")

# 2. rewrite references in tracked text files (bytes, so line endings are kept)
pat = re.compile(rb"\bProject ?(\d{1,2})\b")
def repl(m):
    n = int(m.group(1))
    return NAMES[n].encode() if n in NAMES else m.group(0)

changed = 0
for f in git("ls-files").splitlines():
    if f.lower().endswith((".vcd", ".fst", ".vvp", ".png", ".zip", ".hex")):
        continue
    try:
        data = open(f, "rb").read()
        data.decode("utf-8")
    except Exception:
        continue
    new = pat.sub(repl, data)
    if new != data:
        open(f, "wb").write(new)
        changed += 1
print(f"updated references in {changed} files")

left = subprocess.run(["git", "grep", "-I", "-n", "-E", r"\bProject ?[0-9]+\b"],
                      capture_output=True, text=True).stdout
print("leftover references:", "none" if not left.strip() else "\n" + left)
