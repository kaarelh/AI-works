#!/usr/bin/env python3
"""make_refbf_big.py -- derive refbf_big.rs, the referee's interpreter for the
larger variant of the machine (a ring of 16 cells that count modulo 256), from
refbf.rs (the interpreter for the machine of Section 9, which is left as it is).

Every change is an exact text replacement that must apply exactly once, so the
difference between the two programs is this list and nothing else:
  1. the ring has 16 cells and the cells count modulo 256;
  2. a run can be stopped after a given number of executed commands and is
     then "Capped" (undecided).  The caps are read from the environment
     variables REFBF_CAP_WORLD and REFBF_CAP_FORK (no cap if unset).  The
     author's larger variant uses 4000000 and 400000.  A world run in which a
     loop with events was already detected and which reaches the cap while
     snapshots are still being taken is reported as infinite, as in the
     author's program; the pointer runs then not made are counted ("lost");
  3. the Monte Carlo mode reports what the runs longer than the author's caps
     turn out to be when they are given more steps.

usage: make_refbf_big.py   (reads refbf.rs, writes refbf_big.rs)
"""
import sys

src = open("refbf.rs").read()


def rep(old, new, count=1):
    global src
    if src.count(old) != count:
        sys.exit("replacement does not apply %d time(s) (found %d): %r" % (count, src.count(old), old[:70]))
    src = src.replace(old, new)


rep("// refbf.rs -- the referee's own interpreter for the small machine of Section 9.",
    "// refbf_big.rs -- GENERATED from refbf.rs by make_refbf_big.py; do not edit.\n"
    "// The larger variant: a ring of 16 cells that count modulo 256, with optional\n"
    "// step caps (REFBF_CAP_WORLD, REFBF_CAP_FORK).  Original header follows.\n"
    "// refbf.rs -- the referee's own interpreter for the small machine of Section 9.")
rep("use std::io::Write;\n",
    "use std::io::Write;\nuse std::sync::atomic::{AtomicU64, Ordering};\n"
    "static CAP_WORLD: AtomicU64 = AtomicU64::new(u64::MAX);\nstatic CAP_FORK: AtomicU64 = AtomicU64::new(u64::MAX);\n")
# 1. the machine
rep("    cells: [u8; 4],\n", "    cells: [u8; 16],\n")
rep("cells: [0; 4], events: 0 };", "cells: [0; 16], events: 0 };")
rep("            PLUS => st.cells[h] = (st.cells[h] + 1) & 15,\n", "            PLUS => st.cells[h] = st.cells[h].wrapping_add(1),\n")
rep("            MINUS => st.cells[h] = (st.cells[h] + 15) & 15,\n", "            MINUS => st.cells[h] = st.cells[h].wrapping_sub(1),\n")
rep("            RIGHT => st.head = (st.head + 1) & 3,\n", "            RIGHT => st.head = (st.head + 1) & 15,\n")
rep("            LEFT => st.head = (st.head + 3) & 3,\n", "            LEFT => st.head = (st.head + 15) & 15,\n")
# 2. the caps
rep("    NeedMore, // a finite tape ran out\n", "    NeedMore, // a finite tape ran out\n    Capped,   // stopped at the step cap: undecided\n")
rep("    let mut steps: u64 = 0;\n    loop {\n",
    "    let mut steps: u64 = 0;\n"
    "    let cap = if world.is_none() { CAP_WORLD.load(Ordering::Relaxed) } else { CAP_FORK.load(Ordering::Relaxed) };\n"
    "    loop {\n"
    "        if steps >= cap {\n"
    "            let out = if keep_going { Out::Infinite } else { Out::Capped };\n"
    "            return Res { out, events: st.events, past_end, need, steps };\n"
    "        }\n")
rep("    needmore: u128,              // world run undecided (finite tape ran out)\n",
    "    needmore: u128,              // world run undecided (finite tape ran out)\n"
    "    capped: u128,                // world run stopped at the step cap\n"
    "    capped_hi: u128,             // ... with 70000 events or more so far\n"
    "    g_cap: Vec<u128>,            // completed-history pointer on N goes past the end and is stopped at the cap\n")
rep("        Tally { g: vec![0; nmax + 1],", "        Tally { g_cap: vec![0; nmax + 1], g: vec![0; nmax + 1],")
rep("            Out::NeedMore => self.needmore += w,\n        }\n",
    "            Out::NeedMore => self.needmore += w,\n"
    "            Out::Capped => { self.capped += w; if r.events >= 70000 { self.capped_hi += w; } }\n        }\n")
rep("            (Out::NeedMore, false) => self.g_need_before[n] += w,\n",
    "            (Out::NeedMore, false) => self.g_need_before[n] += w,\n"
    "            (Out::Capped, true) => self.g_cap[n] += w,\n"
    "            (Out::Capped, false) => {}\n")
rep("        self.needmore += o.needmore;\n", "        self.needmore += o.needmore;\n        self.capped += o.capped;\n        self.capped_hi += o.capped_hi;\n")
rep("            self.g_need_before[i] += o.g_need_before[i];\n", "            self.g_need_before[i] += o.g_need_before[i];\n            self.g_cap[i] += o.g_cap[i];\n")
rep("        writeln!(o, \"{}needmore {}\", tag, self.needmore).unwrap();\n",
    "        writeln!(o, \"{}needmore {}\", tag, self.needmore).unwrap();\n"
    "        writeln!(o, \"{}capped {} of_which_70000_events_or_more {}\", tag, self.capped, self.capped_hi).unwrap();\n")
rep("            if self.g[n] != 0 || self.g_need[n] != 0 || self.g_loop[n] != 0 || self.g_need_before[n] != 0 {\n"
    "                writeln!(o, \"{}G {} {} needmore_after {} loop_after {} needmore_before {}\",\n"
    "                         tag, n, self.g[n], self.g_need[n], self.g_loop[n], self.g_need_before[n]).unwrap();\n",
    "            if self.g[n] != 0 || self.g_need[n] != 0 || self.g_loop[n] != 0 || self.g_need_before[n] != 0 || self.g_cap[n] != 0 {\n"
    "                writeln!(o, \"{}G {} {} needmore_after {} loop_after {} needmore_before {} capped_after {}\",\n"
    "                         tag, n, self.g[n], self.g_need[n], self.g_loop[n], self.g_need_before[n], self.g_cap[n]).unwrap();\n")
rep("                    (Out::NeedMore, false) => 'm',\n", "                    (Out::NeedMore, false) => 'm',\n                    (Out::Capped, true) => 'C',\n                    (Out::Capped, false) => 'c',\n")
rep("                    Out::NeedMore => unreachable!(),\n", "                    Out::NeedMore => unreachable!(),\n                    Out::Capped => false,\n")
# 3. the Monte Carlo mode
rep("const AUTHOR_CAP_FORK: u64 = 1 << 22;\nconst AUTHOR_CAP_MAIN: u64 = 1 << 26;\n",
    "const AUTHOR_CAP_FORK: u64 = 400_000;\nconst AUTHOR_CAP_MAIN: u64 = 4_000_000;\n")
rep("    examples: Vec<String>,\n}\n",
    "    examples: Vec<String>,\n"
    "    // world runs of more than AUTHOR_CAP_MAIN steps, by what they turn out to be:\n"
    "    // 0 halt after at most 300 events, 1 halt after 301..69999, 2 halt after 70000 or more,\n"
    "    // 3 silent loop after at most 300, 4 silent loop after more, 5 infinitely many events, 6 still undecided\n"
    "    main_kind: [u64; 7],\n"
    "    fork_cap: Vec<u64>,  // by N: forks stopped at this program's own cap\n"
    "    lost_inf: Vec<u64>,  // by N: forks never made, the world run being reported infinite at the cap\n"
    "    lost_cap: Vec<u64>,  // by N: forks never made, the world run being stopped undecided at the cap\n"
    "}\n")
rep("    let mut cache: Vec<(State, bool, usize, bool)> = Vec::with_capacity(64);\n"
    "    let mut long = Long { fork_halt: vec![0; nmax + 1], fork_loop: vec![0; nmax + 1], ..Default::default() };\n",
    "    let mut cache: Vec<(State, bool, usize, bool, bool)> = Vec::with_capacity(64);\n"
    "    let mut long = Long { fork_halt: vec![0; nmax + 1], fork_loop: vec![0; nmax + 1], fork_cap: vec![0; nmax + 1],\n"
    "                          lost_inf: vec![0; nmax + 1], lost_cap: vec![0; nmax + 1], ..Default::default() };\n")
rep("        if r.steps > AUTHOR_CAP_MAIN { long.main_long += 1; }\n",
    "        if r.steps > AUTHOR_CAP_MAIN {\n"
    "            long.main_long += 1;\n"
    "            let kind = match r.out {\n"
    "                Out::Halt => if r.events <= 300 { 0 } else if r.events < 70000 { 1 } else { 2 },\n"
    "                Out::Silent => if r.events <= 300 { 3 } else { 4 },\n"
    "                Out::Infinite => 5,\n"
    "                _ => 6,\n"
    "            };\n"
    "            long.main_kind[kind] += 1;\n"
    "        }\n"
    "        if snaps.len() < nmax + 1 && (r.out == Out::Infinite || r.out == Out::Capped) {\n"
    "            for n in snaps.len().max(1)..=nmax {\n"
    "                if r.out == Out::Infinite { long.lost_inf[n] += 1; } else { long.lost_cap[n] += 1; }\n"
    "            }\n"
    "        }\n")
rep("found = Some((e.1, e.2, e.3));", "found = Some((e.1, e.2, e.3, e.4));")
rep("            let (halts, need_after, is_long) = match found {\n", "            let (halts, need_after, is_long, capped) = match found {\n")
rep("                    let x = (p.out == Out::Halt, p.need, p.steps > AUTHOR_CAP_FORK);\n",
    "                    let x = (p.out == Out::Halt, p.need, p.steps > AUTHOR_CAP_FORK, p.out == Out::Capped);\n")
rep("                    cache.push((key, x.0, x.1, x.2));\n", "                    cache.push((key, x.0, x.1, x.2, x.3));\n")
rep("            if is_long {\n                if halts { long.fork_halt[n] += 1; } else { long.fork_loop[n] += 1; }\n            }\n",
    "            if is_long {\n"
    "                if capped { long.fork_cap[n] += 1; } else if halts { long.fork_halt[n] += 1; } else { long.fork_loop[n] += 1; }\n"
    "            }\n")
rep("            if halts {\n                all.g[n] += 1;\n",
    "            if capped {\n"
    "                all.g_cap[n] += 1;\n"
    "                if need <= restrict {\n"
    "                    res.g_cap[n] += 1;\n"
    "                }\n"
    "            } else if halts {\n                all.g[n] += 1;\n")
rep("    let mut long = Long { fork_halt: vec![0; nmax + 1], fork_loop: vec![0; nmax + 1], ..Default::default() };\n    for h in handles {\n",
    "    let mut long = Long { fork_halt: vec![0; nmax + 1], fork_loop: vec![0; nmax + 1], fork_cap: vec![0; nmax + 1],\n"
    "                          lost_inf: vec![0; nmax + 1], lost_cap: vec![0; nmax + 1], ..Default::default() };\n    for h in handles {\n")
rep("        for i in 0..=nmax { long.fork_halt[i] += l.fork_halt[i]; long.fork_loop[i] += l.fork_loop[i]; }\n",
    "        for i in 0..=nmax {\n"
    "            long.fork_halt[i] += l.fork_halt[i]; long.fork_loop[i] += l.fork_loop[i]; long.fork_cap[i] += l.fork_cap[i];\n"
    "            long.lost_inf[i] += l.lost_inf[i]; long.lost_cap[i] += l.lost_cap[i];\n"
    "        }\n"
    "        for i in 0..7 { long.main_kind[i] += l.main_kind[i]; }\n")
rep("    println!(\"# world runs of more than 2^26 steps: {} (longest world run {} steps); longest fork {} steps\", long.main_long, long.max_main_steps, long.max_fork_steps);\n",
    "    println!(\"# larger variant: 16 cells modulo 256; this program's caps: world {} fork {} (18446744073709551615 = none)\",\n"
    "             CAP_WORLD.load(Ordering::Relaxed), CAP_FORK.load(Ordering::Relaxed));\n"
    "    println!(\"# world runs of more than {} steps: {} (longest world run {} steps); longest fork {} steps\", AUTHOR_CAP_MAIN, long.main_long, long.max_main_steps, long.max_fork_steps);\n"
    "    println!(\"# of these world runs: halt after <=300 events {}, halt after 301..69999 {}, halt after >=70000 {}, silent loop after <=300 {}, silent loop after >300 {}, infinitely many events {}, undecided at this program's cap {}\",\n"
    "             long.main_kind[0], long.main_kind[1], long.main_kind[2], long.main_kind[3], long.main_kind[4], long.main_kind[5], long.main_kind[6]);\n"
    "    for n in [1usize, 16, 100, 256, 300, 1000, 5000] {\n"
    "        if n <= nmax {\n"
    "            println!(\"# N={}: forks of more than {} steps: halt {} loop {} undecided {} ; forks never made: world reported infinite at the cap {}, world undecided at the cap {}\",\n"
    "                     n, AUTHOR_CAP_FORK, long.fork_halt[n], long.fork_loop[n], long.fork_cap[n], long.lost_inf[n], long.lost_cap[n]);\n"
    "        }\n"
    "    }\n")
rep("    println!(\"# forks of more than 2^22 steps, summed over N:", "    println!(\"# forks of more than the author's fork cap, summed over N:")
rep("fn main() {\n    let a: Vec<String> = env::args().collect();\n",
    "fn main() {\n    let a: Vec<String> = env::args().collect();\n"
    "    if let Ok(v) = env::var(\"REFBF_CAP_WORLD\") { CAP_WORLD.store(v.parse().unwrap(), Ordering::Relaxed); }\n"
    "    if let Ok(v) = env::var(\"REFBF_CAP_FORK\") { CAP_FORK.store(v.parse().unwrap(), Ordering::Relaxed); }\n")
# the fork cache is searched from the newest entry and only 8 entries deep (speed only; the
# tallies do not depend on it), so that runs with a large NMAX stay affordable
rep("            for e in cache.iter() {\n", "            for e in cache.iter().rev().take(8) {\n")
open("refbf_big.rs", "w").write(src)
print("wrote refbf_big.rs")
