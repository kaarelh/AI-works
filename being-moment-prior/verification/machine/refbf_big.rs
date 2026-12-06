// refbf_big.rs -- GENERATED from refbf.rs by make_refbf_big.py; do not edit.
// The larger variant: a ring of 16 cells that count modulo 256, with optional
// step caps (REFBF_CAP_WORLD, REFBF_CAP_FORK).  Original header follows.
// refbf.rs -- the referee's own interpreter for the small machine of Section 9.
//
// Written from the prose description in Section 9 of note.md alone, before
// the author's C program and Python interpreter were read.  The choices made
// where the prose is silent are marked "CHOICE" below.
//
// Machine (as I read the note):
//   * eight commands, drawn uniformly, read from the command tape only when
//     the program counter reaches a position that has not been read yet;
//   * a ring of 4 cells, each counting modulo 16; a head on one cell;
//   * '+' '-' change the current cell by one; '>' '<' move the head;
//   * '[' is a mark and does nothing when executed;
//   * ']' : if the current cell is not zero, jump to just after the matching
//     '[' (to position 0 if there is no matching '['); otherwise go on;
//   * '!' is an event; 'H' halts.
//   CHOICE 1: all cells start at 0 (the head position is irrelevant on a ring).
//   CHOICE 2: "matching" is the usual static nesting of brackets in the text
//             of the program (a ']' closes the nearest '[' before it that is
//             not yet closed).  Because commands are read in order of
//             position, this is fixed at the moment the ']' is read.
//   CHOICE 3: my own numbering of the commands (the note gives none):
//             0 '+', 1 '-', 2 '>', 3 '<', 4 '[', 5 ']', 6 '!', 7 'H'.
//
// Three readings of the same machine:
//   world:            '!' adds one being-moment.  Outcome: halt after N events,
//                     or silent loop after N events, or infinitely many events.
//   stopping pointer: the same run; halting after n >= 1 events points at n.
//   completed-history pointer on a completed world of N being-moments:
//                     the first N executions of '!' are advances; every later
//                     execution of '!' "returns and sets the current cell to 0"
//   CHOICE 4: *every* execution of '!' after the N-th zeroes the cell, not
//             only the first one.
//   G(N) = probability that this pointer executes at least one '!' beyond the
//          N-th and later halts.
//
// A run that does not halt is detected exactly: between two readings of new
// commands the machine is a deterministic finite system on the state
// (pc, head, cells [, events so far, capped at N, for the completed-history
// pointer]); Brent's cycle detection finds a repeat of that state.  For the
// world, the cycle is silent if no event happened between the two equal
// states, else there are infinitely many events.
//
// Modes of this program:
//   flat L NMAX        every one of the 8^L tapes, every run from scratch,
//                      the completed-history pointer from scratch for every
//                      N = 1..NMAX.  No shortcuts.
//   flatdump L NMAX    the same, one line per tape (for tape-by-tape diffs).
//   tree L NMAX        the same quantities by walking the tree of prefixes
//                      (a run that is decided after k commands is counted
//                      8^(L-k) times) and by starting the completed-history
//                      runs from snapshots of the world run.
//   mc NTAPES SEED NMAX RESTRICT THREADS
//                      Monte Carlo over random tapes, with my own generator
//                      (xoshiro256++ seeded by splitmix64).  RESTRICT is the
//                      tape length for the restricted tallies (9 to compare
//                      with exact enumeration of nine commands).
//   pairs NPAIRS SEED THREADS
//                      the prior on being-moments sampled directly: independent
//                      (world tape, pointer tape) pairs, pointer run on the world.
//   one "<program>" NMAX   run one program given as text, print everything.

use std::collections::BTreeMap;
use std::env;
use std::io::Write;
use std::sync::atomic::{AtomicU64, Ordering};
static CAP_WORLD: AtomicU64 = AtomicU64::new(u64::MAX);
static CAP_FORK: AtomicU64 = AtomicU64::new(u64::MAX);

const PLUS: u8 = 0;
const MINUS: u8 = 1;
const RIGHT: u8 = 2;
const LEFT: u8 = 3;
const OPEN: u8 = 4;
const CLOSE: u8 = 5;
const EVENT: u8 = 6;
const HALT: u8 = 7;
const SYM: [char; 8] = ['+', '-', '>', '<', '[', ']', '!', 'H'];

// ---------------------------------------------------------------- generator
struct Rng {
    s: [u64; 4],
    buf: u64,
    left: u32,
}
fn splitmix(x: &mut u64) -> u64 {
    *x = x.wrapping_add(0x9E3779B97F4A7C15);
    let mut z = *x;
    z = (z ^ (z >> 30)).wrapping_mul(0xBF58476D1CE4E5B9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94D049BB133111EB);
    z ^ (z >> 31)
}
impl Rng {
    fn new(seed: u64) -> Rng {
        let mut x = seed;
        let s = [splitmix(&mut x), splitmix(&mut x), splitmix(&mut x), splitmix(&mut x)];
        Rng { s, buf: 0, left: 0 }
    }
    fn next64(&mut self) -> u64 {
        let r = self.s[0].wrapping_add(self.s[3]).rotate_left(23).wrapping_add(self.s[0]);
        let t = self.s[1] << 17;
        self.s[2] ^= self.s[0];
        self.s[3] ^= self.s[1];
        self.s[1] ^= self.s[2];
        self.s[0] ^= self.s[3];
        self.s[2] ^= t;
        self.s[3] = self.s[3].rotate_left(45);
        r
    }
    // one command = three bits; 21 commands from the top 63 bits of a word
    fn cmd(&mut self) -> u8 {
        if self.left == 0 {
            self.buf = self.next64() >> 1;
            self.left = 21;
        }
        let c = (self.buf & 7) as u8;
        self.buf >>= 3;
        self.left -= 1;
        c
    }
}

// --------------------------------------------------------------------- tape
// The commands read so far, with the jump target of every ']'.
struct Tape {
    cmds: Vec<u8>,
    jump: Vec<usize>,
    open: Vec<usize>, // positions of '[' not yet closed
    fixed: Option<Vec<u8>>, // a finite tape (exact enumeration), or
    rng: Option<Rng>,       // a random one
}
impl Tape {
    fn fixed(v: Vec<u8>) -> Tape {
        Tape { cmds: vec![], jump: vec![], open: vec![], fixed: Some(v), rng: None }
    }
    fn random(rng: Rng) -> Tape {
        Tape { cmds: Vec::with_capacity(64), jump: Vec::with_capacity(64), open: vec![], fixed: None, rng: Some(rng) }
    }
    fn reset(&mut self) {
        self.cmds.clear();
        self.jump.clear();
        self.open.clear();
    }
    // read one more command; false if a finite tape has no more
    fn extend(&mut self) -> bool {
        let p = self.cmds.len();
        let c = match (&self.fixed, &mut self.rng) {
            (Some(v), _) => {
                if p >= v.len() {
                    return false;
                }
                v[p]
            }
            (None, Some(r)) => r.cmd(),
            _ => unreachable!(),
        };
        let mut j = 0usize;
        if c == OPEN {
            self.open.push(p);
        } else if c == CLOSE {
            j = match self.open.pop() {
                Some(q) => q + 1,
                None => 0,
            };
        }
        self.cmds.push(c);
        self.jump.push(j);
        true
    }
}

// ---------------------------------------------------------------------- run
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
struct State {
    pc: usize,
    head: u8,
    cells: [u8; 16],
    events: u64, // number of advances / being-moments so far
}
const INIT: State = State { pc: 0, head: 0, cells: [0; 16], events: 0 };

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Out {
    Halt,
    Silent,   // never halts, no further events
    Infinite, // never halts, infinitely many events (world mode only)
    NeedMore, // a finite tape ran out
    Capped,   // stopped at the step cap: undecided
}
#[derive(Clone, Copy, Debug)]
struct Res {
    out: Out,
    events: u64,
    past_end: bool, // completed-history pointer: an advance past the end happened
    need: usize,    // number of commands this run has read
    steps: u64,     // number of commands executed by this call of run()
}
#[derive(Clone, Copy, Debug)]
struct Snap {
    st: State,   // the state at the moment an '!' is about to be executed
    need: usize, // commands read by the run up to and including that '!'
}

// world = None            : the plain machine (world, stopping pointer)
// world = Some(n)         : completed-history pointer on a world of n
// start, need0            : where to start (INIT, 0 for a run from scratch)
// snaps                   : if given, the state before each of the first
//                           `max_snaps` executions of '!' is stored
fn run(tape: &mut Tape, world: Option<u64>, start: State, need0: usize,
       mut snaps: Option<&mut Vec<Snap>>, max_snaps: usize) -> Res {
    let mut st = start;
    let mut need = need0;
    let mut past_end = false;
    // Brent's cycle detection, restarted whenever a new command is read
    let mut saved = st;
    let mut power: u64 = 1;
    let mut lam: u64 = 0;
    // set when a loop with events has been detected in the plain machine but
    // snapshots of further executions of '!' are still wanted
    let mut keep_going = false;
    let mut steps: u64 = 0;
    let cap = if world.is_none() { CAP_WORLD.load(Ordering::Relaxed) } else { CAP_FORK.load(Ordering::Relaxed) };
    loop {
        if steps >= cap {
            let out = if keep_going { Out::Infinite } else { Out::Capped };
            return Res { out, events: st.events, past_end, need, steps };
        }
        if st.pc == tape.cmds.len() {
            if !tape.extend() {
                return Res { out: Out::NeedMore, events: st.events, past_end, need, steps };
            }
            saved = st;
            power = 1;
            lam = 0;
        }
        if st.pc + 1 > need {
            need = st.pc + 1;
        }
        let c = tape.cmds[st.pc];
        let h = st.head as usize;
        steps += 1;
        match c {
            PLUS => st.cells[h] = st.cells[h].wrapping_add(1),
            MINUS => st.cells[h] = st.cells[h].wrapping_sub(1),
            RIGHT => st.head = (st.head + 1) & 15,
            LEFT => st.head = (st.head + 15) & 15,
            OPEN => {}
            CLOSE => {
                if st.cells[h] != 0 {
                    st.pc = tape.jump[st.pc];
                    // no pc increment
                    lam += 1;
                    if !keep_going && cycle(&st, &saved, world) {
                        let f = finish(&st, &saved, world, past_end, need, steps);
                        if f.out == Out::Infinite && snaps.as_deref().map_or(false, |v| v.len() < max_snaps) {
                            keep_going = true; // go round the loop until the snapshots are complete
                        } else {
                            return f;
                        }
                    }
                    if lam == power {
                        saved = st;
                        power *= 2;
                        lam = 0;
                    }
                    continue;
                }
            }
            EVENT => {
                if let Some(v) = snaps.as_deref_mut() {
                    if v.len() < max_snaps {
                        v.push(Snap { st, need });
                    }
                    if keep_going && v.len() >= max_snaps {
                        // a world with infinitely many events, all snapshots taken
                        return Res { out: Out::Infinite, events: st.events, past_end, need, steps };
                    }
                }
                match world {
                    None => st.events += 1,
                    Some(n) => {
                        if st.events < n {
                            st.events += 1;
                        } else {
                            st.cells[h] = 0;
                            past_end = true;
                        }
                    }
                }
            }
            HALT => {
                return Res { out: Out::Halt, events: st.events, past_end, need, steps };
            }
            _ => unreachable!(),
        }
        st.pc += 1;
        lam += 1;
        if !keep_going && cycle(&st, &saved, world) {
            let f = finish(&st, &saved, world, past_end, need, steps);
            if f.out == Out::Infinite && snaps.as_deref().map_or(false, |v| v.len() < max_snaps) {
                keep_going = true; // go round the loop until the snapshots are complete
            } else {
                return f;
            }
        }
        if lam == power {
            saved = st;
            power *= 2;
            lam = 0;
        }
    }
}
#[inline]
fn cycle(st: &State, saved: &State, world: Option<u64>) -> bool {
    if st.pc != saved.pc || st.head != saved.head || st.cells != saved.cells {
        return false;
    }
    match world {
        None => true,                         // the event count is not part of the plain machine's state
        Some(_) => st.events == saved.events, // it is, for the completed-history pointer, until it reaches N
    }
}
fn finish(st: &State, saved: &State, world: Option<u64>, past_end: bool, need: usize, steps: u64) -> Res {
    let out = match world {
        None => {
            if st.events == saved.events {
                Out::Silent
            } else {
                Out::Infinite
            }
        }
        Some(_) => Out::Silent,
    };
    Res { out, events: st.events, past_end, need, steps }
}

// ------------------------------------------------------------------ tallies
#[derive(Default, Clone)]
struct Tally {
    total: u128,
    halt: BTreeMap<u64, u128>,   // halt after N events
    silent: BTreeMap<u64, u128>, // silent loop after N events
    infinite: u128,
    needmore: u128,              // world run undecided (finite tape ran out)
    capped: u128,                // world run stopped at the step cap
    capped_hi: u128,             // ... with 70000 events or more so far
    g_cap: Vec<u128>,            // completed-history pointer on N goes past the end and is stopped at the cap
    g: Vec<u128>,                // g[N]: completed-history pointer on N goes past the end and halts
    g_need: Vec<u128>,           // ... goes past the end and then the tape runs out
    g_loop: Vec<u128>,           // ... goes past the end and never halts
    g_need_before: Vec<u128>,    // completed-history run undecided before any advance past the end
}
impl Tally {
    fn new(nmax: usize) -> Tally {
        Tally { g_cap: vec![0; nmax + 1], g: vec![0; nmax + 1], g_need: vec![0; nmax + 1], g_loop: vec![0; nmax + 1],
                g_need_before: vec![0; nmax + 1], ..Default::default() }
    }
    fn world(&mut self, r: &Res, w: u128) {
        match r.out {
            Out::Halt => *self.halt.entry(r.events).or_insert(0) += w,
            Out::Silent => *self.silent.entry(r.events).or_insert(0) += w,
            Out::Infinite => self.infinite += w,
            Out::NeedMore => self.needmore += w,
            Out::Capped => { self.capped += w; if r.events >= 70000 { self.capped_hi += w; } }
        }
    }
    fn pointer(&mut self, n: usize, r: &Res, w: u128) {
        match (r.out, r.past_end) {
            (Out::Halt, true) => self.g[n] += w,
            (Out::NeedMore, true) => self.g_need[n] += w,
            (Out::NeedMore, false) => self.g_need_before[n] += w,
            (Out::Capped, true) => self.g_cap[n] += w,
            (Out::Capped, false) => {}
            (_, true) => self.g_loop[n] += w,
            _ => {}
        }
    }
    fn add(&mut self, o: &Tally) {
        self.total += o.total;
        for (k, v) in &o.halt { *self.halt.entry(*k).or_insert(0) += v; }
        for (k, v) in &o.silent { *self.silent.entry(*k).or_insert(0) += v; }
        self.infinite += o.infinite;
        self.needmore += o.needmore;
        self.capped += o.capped;
        self.capped_hi += o.capped_hi;
        for i in 0..self.g.len() {
            self.g[i] += o.g[i];
            self.g_need[i] += o.g_need[i];
            self.g_loop[i] += o.g_loop[i];
            self.g_need_before[i] += o.g_need_before[i];
            self.g_cap[i] += o.g_cap[i];
        }
    }
    fn print(&self, tag: &str) {
        let out = std::io::stdout();
        let mut o = out.lock();
        writeln!(o, "{}total {}", tag, self.total).unwrap();
        writeln!(o, "{}infinite {}", tag, self.infinite).unwrap();
        writeln!(o, "{}needmore {}", tag, self.needmore).unwrap();
        writeln!(o, "{}capped {} of_which_70000_events_or_more {}", tag, self.capped, self.capped_hi).unwrap();
        for (k, v) in &self.halt { writeln!(o, "{}halt {} {}", tag, k, v).unwrap(); }
        for (k, v) in &self.silent { writeln!(o, "{}silent {} {}", tag, k, v).unwrap(); }
        for n in 1..self.g.len() {
            if self.g[n] != 0 || self.g_need[n] != 0 || self.g_loop[n] != 0 || self.g_need_before[n] != 0 || self.g_cap[n] != 0 {
                writeln!(o, "{}G {} {} needmore_after {} loop_after {} needmore_before {} capped_after {}",
                         tag, n, self.g[n], self.g_need[n], self.g_loop[n], self.g_need_before[n], self.g_cap[n]).unwrap();
            }
        }
    }
}

fn text(v: &[u8]) -> String {
    v.iter().map(|&c| SYM[c as usize]).collect()
}

// ------------------------------------------------------------- flat mode
fn flat(l: usize, nmax: usize, dump: bool) {
    let mut t = Tally::new(nmax);
    let count: u64 = 1u64 << (3 * l);
    let stdout = std::io::stdout();
    let mut o = std::io::BufWriter::new(stdout.lock());
    for idx in 0..count {
        // position i of the tape is the i-th base-8 digit of idx, most significant first
        let v: Vec<u8> = (0..l).map(|i| ((idx >> (3 * (l - 1 - i))) & 7) as u8).collect();
        let mut tape = Tape::fixed(v.clone());
        let r = run(&mut tape, None, INIT, 0, None, 0);
        t.total += 1;
        t.world(&r, 1);
        if dump {
            write!(o, "{} {:?} {} need {} |", text(&v), r.out, r.events, r.need).unwrap();
        }
        for n in 1..=nmax {
            let mut tp = Tape::fixed(v.clone());
            let p = run(&mut tp, Some(n as u64), INIT, 0, None, 0);
            t.pointer(n, &p, 1);
            if dump {
                let code = match (p.out, p.past_end) {
                    (Out::Halt, true) => 'G',
                    (Out::Halt, false) => 'h',
                    (Out::NeedMore, true) => 'M',
                    (Out::NeedMore, false) => 'm',
                    (Out::Capped, true) => 'C',
                    (Out::Capped, false) => 'c',
                    (_, true) => 'L',
                    (_, false) => 'l',
                };
                write!(o, "{}", code).unwrap();
            }
        }
        if dump {
            writeln!(o).unwrap();
        }
    }
    drop(o);
    if !dump {
        t.print("");
    }
}

// ------------------------------------------------------------- tree mode
// For a prefix of k commands: every run that reads exactly k commands and is
// then decided is counted with weight 8^(L-k).  A run that reads fewer than k
// commands was counted at an ancestor.  Runs that want more are followed into
// the 8 children, or counted as undecided at depth L.
fn tree_node(prefix: &mut Vec<u8>, l: usize, nmax: usize, t: &mut Tally, snaps: &mut Vec<Snap>) {
    let k = prefix.len();
    let w: u128 = 1u128 << (3 * (l - k));
    let mut more = false;
    let mut tape = Tape::fixed(prefix.clone());
    snaps.clear();
    let r = run(&mut tape, None, INIT, 0, Some(snaps), nmax + 1);
    if r.out == Out::NeedMore {
        if k == l { t.world(&r, 1); } else { more = true; }
    } else if r.need == k {
        t.world(&r, w);
    }
    // completed-history pointer on a world of n: identical to the plain run
    // until the plain run executes its (n+1)-th '!'
    let local: Vec<Snap> = snaps.clone();
    for n in 1..=nmax {
        if local.len() >= n + 1 {
            let s = local[n];
            debug_assert!(s.st.events == n as u64);
            let p = run(&mut tape, Some(n as u64), s.st, s.need, None, 0);
            if p.out == Out::NeedMore {
                if k == l { t.pointer(n, &p, 1); } else { more = true; }
            } else if p.need == k {
                t.pointer(n, &p, w);
            }
        } else {
            // never reaches an (n+1)-th '!' on this prefix: same as the plain run
            if r.out == Out::NeedMore && k == l {
                t.g_need_before[n] += 1;
            }
        }
    }
    if more {
        for c in 0..8u8 {
            prefix.push(c);
            tree_node(prefix, l, nmax, t, snaps);
            prefix.pop();
        }
    }
}
fn tree(l: usize, nmax: usize) {
    let mut t = Tally::new(nmax);
    t.total = 1u128 << (3 * l);
    let mut prefix = vec![];
    let mut snaps = vec![];
    tree_node(&mut prefix, l, nmax, &mut t, &mut snaps);
    t.print("");
}

// --------------------------------------------------------------- mc mode
// The author's program stops a completed-history fork after 2^22 executed
// commands and a world run after 2^26, and counts such runs as undecided.
// This program has no such caps; it records which runs exceed them.
const AUTHOR_CAP_FORK: u64 = 400_000;
const AUTHOR_CAP_MAIN: u64 = 4_000_000;
#[derive(Default)]
struct Long {
    fork_halt: Vec<u64>, // by N: forks that needed more than AUTHOR_CAP_FORK steps and halted
    fork_loop: Vec<u64>, // ... and looped
    main_long: u64,      // world runs that needed more than AUTHOR_CAP_MAIN steps
    max_fork_steps: u64,
    max_main_steps: u64,
    examples: Vec<String>,
    // world runs of more than AUTHOR_CAP_MAIN steps, by what they turn out to be:
    // 0 halt after at most 300 events, 1 halt after 301..69999, 2 halt after 70000 or more,
    // 3 silent loop after at most 300, 4 silent loop after more, 5 infinitely many events, 6 still undecided
    main_kind: [u64; 7],
    fork_cap: Vec<u64>,  // by N: forks stopped at this program's own cap
    lost_inf: Vec<u64>,  // by N: forks never made, the world run being reported infinite at the cap
    lost_cap: Vec<u64>,  // by N: forks never made, the world run being stopped undecided at the cap
}
fn mc_worker(ntapes: u64, seed: u64, nmax: usize, restrict: usize) -> (Tally, Tally, u64, u64, Long) {
    let mut all = Tally::new(nmax);
    let mut res = Tally::new(nmax); // only runs that read at most `restrict` commands
    let mut tape = Tape::random(Rng::new(seed));
    let mut snaps: Vec<Snap> = Vec::with_capacity(nmax + 2);
    let mut cache: Vec<(State, bool, usize, bool, bool)> = Vec::with_capacity(64);
    let mut long = Long { fork_halt: vec![0; nmax + 1], fork_loop: vec![0; nmax + 1], fork_cap: vec![0; nmax + 1],
                          lost_inf: vec![0; nmax + 1], lost_cap: vec![0; nmax + 1], ..Default::default() };
    let mut maxlen: u64 = 0;
    let mut sumlen: u64 = 0;
    for _ in 0..ntapes {
        tape.reset();
        snaps.clear();
        let r = run(&mut tape, None, INIT, 0, Some(&mut snaps), nmax + 1);
        all.total += 1;
        res.total += 1;
        all.world(&r, 1);
        if r.steps > long.max_main_steps { long.max_main_steps = r.steps; }
        if r.steps > AUTHOR_CAP_MAIN {
            long.main_long += 1;
            let kind = match r.out {
                Out::Halt => if r.events <= 300 { 0 } else if r.events < 70000 { 1 } else { 2 },
                Out::Silent => if r.events <= 300 { 3 } else { 4 },
                Out::Infinite => 5,
                _ => 6,
            };
            long.main_kind[kind] += 1;
        }
        if snaps.len() < nmax + 1 && (r.out == Out::Infinite || r.out == Out::Capped) {
            for n in snaps.len().max(1)..=nmax {
                if r.out == Out::Infinite { long.lost_inf[n] += 1; } else { long.lost_cap[n] += 1; }
            }
        }
        if r.need <= restrict {
            res.world(&r, 1);
        } else {
            res.needmore += 1;
        }
        cache.clear();
        let m = if snaps.len() >= 1 { snaps.len() - 1 } else { 0 };
        for n in 1..=m.min(nmax) {
            let s = snaps[n];
            // the continuation after the failed advance depends only on
            // (pc, head, cells) and the tape, not on n
            let key = State { events: 0, ..s.st };
            let mut found = None;
            for e in cache.iter().rev().take(8) {
                if e.0 == key {
                    found = Some((e.1, e.2, e.3, e.4));
                    break;
                }
            }
            let (halts, need_after, is_long, capped) = match found {
                Some(x) => x,
                None => {
                    let p = run(&mut tape, Some(n as u64), s.st, 0, None, 0);
                    if p.steps > long.max_fork_steps { long.max_fork_steps = p.steps; }
                    let x = (p.out == Out::Halt, p.need, p.steps > AUTHOR_CAP_FORK, p.out == Out::Capped);
                    if x.2 && long.examples.len() < 40 {
                        long.examples.push(format!("tape {} (commands read so far), world run {:?} after {} events; fork at N={} from pc {}: {:?} after {} steps",
                            text(&tape.cmds), r.out, r.events, n, s.st.pc, p.out, p.steps));
                    }
                    cache.push((key, x.0, x.1, x.2, x.3));
                    x
                }
            };
            if is_long {
                if capped { long.fork_cap[n] += 1; } else if halts { long.fork_halt[n] += 1; } else { long.fork_loop[n] += 1; }
            }
            let need = need_after.max(s.need);
            if capped {
                all.g_cap[n] += 1;
                if need <= restrict {
                    res.g_cap[n] += 1;
                }
            } else if halts {
                all.g[n] += 1;
                if need <= restrict {
                    res.g[n] += 1;
                }
            } else {
                all.g_loop[n] += 1;
                if need <= restrict {
                    res.g_loop[n] += 1;
                }
            }
        }
        let len = tape.cmds.len() as u64;
        sumlen += len;
        if len > maxlen {
            maxlen = len;
        }
    }
    (all, res, maxlen, sumlen, long)
}
fn mc(ntapes: u64, seed: u64, nmax: usize, restrict: usize, threads: u64) {
    let per = ntapes / threads;
    let mut handles = vec![];
    for i in 0..threads {
        let sd = seed.wrapping_mul(1_000_003).wrapping_add(i + 1);
        handles.push(std::thread::spawn(move || mc_worker(per, sd, nmax, restrict)));
    }
    let mut all = Tally::new(nmax);
    let mut res = Tally::new(nmax);
    let mut maxlen = 0;
    let mut sumlen = 0;
    let mut long = Long { fork_halt: vec![0; nmax + 1], fork_loop: vec![0; nmax + 1], fork_cap: vec![0; nmax + 1],
                          lost_inf: vec![0; nmax + 1], lost_cap: vec![0; nmax + 1], ..Default::default() };
    for h in handles {
        let (a, r, m, s, l) = h.join().unwrap();
        all.add(&a);
        res.add(&r);
        if m > maxlen { maxlen = m; }
        sumlen += s;
        for i in 0..=nmax {
            long.fork_halt[i] += l.fork_halt[i]; long.fork_loop[i] += l.fork_loop[i]; long.fork_cap[i] += l.fork_cap[i];
            long.lost_inf[i] += l.lost_inf[i]; long.lost_cap[i] += l.lost_cap[i];
        }
        for i in 0..7 { long.main_kind[i] += l.main_kind[i]; }
        long.main_long += l.main_long;
        long.max_fork_steps = long.max_fork_steps.max(l.max_fork_steps);
        long.max_main_steps = long.max_main_steps.max(l.max_main_steps);
        long.examples.extend(l.examples);
    }
    println!("# referee Monte Carlo: tapes {} seed {} nmax {} restrict {} threads {}", per * threads, seed, nmax, restrict, threads);
    println!("# longest tape read {}  mean commands read {:.4}", maxlen, sumlen as f64 / (per * threads) as f64);
    println!("# larger variant: 16 cells modulo 256; this program's caps: world {} fork {} (18446744073709551615 = none)",
             CAP_WORLD.load(Ordering::Relaxed), CAP_FORK.load(Ordering::Relaxed));
    println!("# world runs of more than {} steps: {} (longest world run {} steps); longest fork {} steps", AUTHOR_CAP_MAIN, long.main_long, long.max_main_steps, long.max_fork_steps);
    println!("# of these world runs: halt after <=300 events {}, halt after 301..69999 {}, halt after >=70000 {}, silent loop after <=300 {}, silent loop after >300 {}, infinitely many events {}, undecided at this program's cap {}",
             long.main_kind[0], long.main_kind[1], long.main_kind[2], long.main_kind[3], long.main_kind[4], long.main_kind[5], long.main_kind[6]);
    for n in [1usize, 16, 100, 256, 300, 1000, 5000] {
        if n <= nmax {
            println!("# N={}: forks of more than {} steps: halt {} loop {} undecided {} ; forks never made: world reported infinite at the cap {}, world undecided at the cap {}",
                     n, AUTHOR_CAP_FORK, long.fork_halt[n], long.fork_loop[n], long.fork_cap[n], long.lost_inf[n], long.lost_cap[n]);
        }
    }
    let (lh, ll): (u64, u64) = (long.fork_halt.iter().sum(), long.fork_loop.iter().sum());
    println!("# forks of more than the author's fork cap, summed over N: {} that halt, {} that loop; at N=1: {} / {}; at N=16: {} / {}; at N={}: {} / {}",
             lh, ll, long.fork_halt.get(1).unwrap_or(&0), long.fork_loop.get(1).unwrap_or(&0),
             long.fork_halt.get(16).unwrap_or(&0), long.fork_loop.get(16).unwrap_or(&0),
             nmax, long.fork_halt[nmax], long.fork_loop[nmax]);
    for e in &long.examples { println!("# long fork: {}", e); }
    all.print("all ");
    res.print(&format!("r{} ", restrict));
}

// ------------------------------------------------------------ pairs mode
// The prior on being-moments sampled directly from its definition (Section 1
// of the note): draw a world tape and a pointer tape independently; run the
// world; run the pointer on that world; if the pointer stops at a being-moment
// of the world, that (world, being-moment) is one outcome.
//   mu:   the pointer is a stopping pointer in every world.  It stops at
//         being-moment n if it halts after n >= 1 advances and the world has
//         at least n being-moments (otherwise the advance never returns).
//   mu^c: in a world that halts after N >= 1 being-moments the pointer is the
//         completed-history pointer on N (no limit on N here); in all other
//         worlds it is the stopping pointer.
// Nothing here uses A(n), G(N) or any formula of the note.
const PK: [&str; 16] = ["outcomes", "infinite world", "world of at most 10", "first", "0<r<=0.01", "0.01<r<=0.1",
                        "0.1<r<1/2", "r=1/2", "1/2<r<1", "r=1", "finite world >=12", ">=12: first", ">=12: r<=1/8",
                        ">=12: last", "last via end, N>300", "last via end, N<=300"];
fn pair_classify(t: &mut [u64; 16], total: Option<u64>, k: u64) {
    t[0] += 1;
    match total {
        None => {
            t[1] += 1;
            if k == 1 { t[3] += 1; }
        }
        Some(n) => {
            if n <= 10 { t[2] += 1; }
            if k == 1 { t[3] += 1; }
            if 100 * k <= n { t[4] += 1; }
            else if 10 * k <= n { t[5] += 1; }
            else if 2 * k < n { t[6] += 1; }
            else if 2 * k == n { t[7] += 1; }
            else if k < n { t[8] += 1; }
            else { t[9] += 1; }
            if n >= 12 {
                t[10] += 1;
                if k == 1 { t[11] += 1; }
                if 8 * k <= n { t[12] += 1; }
                if k == n { t[13] += 1; }
            }
        }
    }
}
fn pairs_worker(npairs: u64, seed: u64) -> ([u64; 16], [u64; 16]) {
    let mut mu = [0u64; 16];
    let mut muc = [0u64; 16];
    let mut world = Tape::random(Rng::new(seed));
    let mut ptr = Tape::random(Rng::new(seed ^ 0xA5A5_5A5A_DEAD_BEEF));
    for _ in 0..npairs {
        world.reset();
        let w = run(&mut world, None, INIT, 0, None, 0);
        let total: Option<u64> = match w.out {
            Out::Infinite => None,
            _ => Some(w.events),
        };
        if total == Some(0) {
            continue; // a world with no being-moment: no outcome
        }
        ptr.reset();
        let p = run(&mut ptr, None, INIT, 0, None, 0);
        // stopping pointer
        let stop_rank: Option<u64> = if p.out == Out::Halt && p.events >= 1 && total.map_or(true, |n| p.events <= n) {
            Some(p.events)
        } else {
            None
        };
        if let Some(k) = stop_rank {
            pair_classify(&mut mu, total, k);
        }
        // completed-history pointer where the world halted
        if w.out == Out::Halt {
            let n = w.events;
            if let Some(k) = stop_rank {
                pair_classify(&mut muc, total, k);
            } else {
                // the plain pointer run did not stop inside the world.  If it makes more than n
                // advances on an infinite history, the completed-history pointer differs from it.
                let exceeds = match p.out {
                    Out::Halt => p.events > n,
                    Out::Infinite => true,
                    Out::Silent => p.events > n,
                    Out::NeedMore => unreachable!(),
                    Out::Capped => false,
                };
                if exceeds {
                    let q = run(&mut ptr, Some(n), INIT, 0, None, 0);
                    if q.out == Out::Halt {
                        assert!(q.past_end && q.events == n);
                        pair_classify(&mut muc, total, n);
                        if n > 300 { muc[14] += 1; } else { muc[15] += 1; }
                    }
                }
            }
        } else if let Some(k) = stop_rank {
            pair_classify(&mut muc, total, k);
        }
    }
    (mu, muc)
}
fn pairs(npairs: u64, seed: u64, threads: u64) {
    let per = npairs / threads;
    let mut handles = vec![];
    for i in 0..threads {
        let sd = seed.wrapping_mul(1_000_003).wrapping_add(i + 1);
        handles.push(std::thread::spawn(move || pairs_worker(per, sd)));
    }
    let mut mu = [0u64; 16];
    let mut muc = [0u64; 16];
    for h in handles {
        let (a, b) = h.join().unwrap();
        for i in 0..16 { mu[i] += a[i]; muc[i] += b[i]; }
    }
    println!("# referee pair simulation: pairs {} seed {} threads {}", per * threads, seed, threads);
    println!("pairs {}", per * threads);
    for i in 0..16 { println!("mu | {} | {}", PK[i], mu[i]); }
    for i in 0..16 { println!("muc | {} | {}", PK[i], muc[i]); }
}

// -------------------------------------------------------------- one program
fn one(prog: &str, nmax: usize) {
    let v: Vec<u8> = prog.chars().map(|ch| SYM.iter().position(|&s| s == ch).expect("bad command") as u8).collect();
    let mut tape = Tape::fixed(v.clone());
    let r = run(&mut tape, None, INIT, 0, None, 0);
    println!("program {}  world: {:?} events {} commands read {}", prog, r.out, r.events, r.need);
    for n in 1..=nmax {
        let mut tp = Tape::fixed(v.clone());
        let p = run(&mut tp, Some(n as u64), INIT, 0, None, 0);
        println!("  completed-history pointer on N={}: {:?} after {} advances, past_end {}, commands read {}", n, p.out, p.events, p.past_end, p.need);
    }
}

fn main() {
    let a: Vec<String> = env::args().collect();
    if let Ok(v) = env::var("REFBF_CAP_WORLD") { CAP_WORLD.store(v.parse().unwrap(), Ordering::Relaxed); }
    if let Ok(v) = env::var("REFBF_CAP_FORK") { CAP_FORK.store(v.parse().unwrap(), Ordering::Relaxed); }
    if a.len() < 2 {
        eprintln!("usage: see the header of refbf.rs");
        return;
    }
    match a[1].as_str() {
        "flat" => flat(a[2].parse().unwrap(), a[3].parse().unwrap(), false),
        "flatdump" => flat(a[2].parse().unwrap(), a[3].parse().unwrap(), true),
        "tree" => tree(a[2].parse().unwrap(), a[3].parse().unwrap()),
        "mc" => mc(a[2].parse().unwrap(), a[3].parse().unwrap(), a[4].parse().unwrap(), a[5].parse().unwrap(), a[6].parse().unwrap()),
        "pairs" => pairs(a[2].parse().unwrap(), a[3].parse().unwrap(), a[4].parse().unwrap()),
        "one" => one(&a[2], a[3].parse().unwrap()),
        _ => eprintln!("unknown mode"),
    }
}
