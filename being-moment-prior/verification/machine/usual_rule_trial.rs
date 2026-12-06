// usual_rule_trial.rs -- referee's check of one sentence of Section 9:
//   "with Brainfuck's usual rule ("skip the body if the cell is zero") the scan
//    for the closing bracket is a random walk, the number of commands read has
//    a tail of order t^(-1/2), and in a trial 2.0% of a million random tapes
//    needed more than 2048 commands."
// The author's folder has no program for this trial, so the variant machine is
// my reading of the sentence:
//   '['  if the current cell is zero, skip to just after the matching ']'
//        (the tape is scanned forward, reading commands, until the brackets
//        balance); otherwise go on;
//   ']'  if the current cell is not zero, jump back to just after the matching
//        '[' ; an unmatched ']' either jumps to command 0 (variant A, as on the
//        note's machine) or does nothing (variant B);
//   everything else as on the note's machine (ring of 4 cells modulo 16).
// A run stops when it halts, when it repeats a state without reading a new
// command (Brent), or when it has read more than LIMIT commands.
// usage: usual_rule_trial NTAPES SEED LIMIT

use std::env;

struct Rng { s: [u64; 4], buf: u64, left: u32 }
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
        Rng { s: [splitmix(&mut x), splitmix(&mut x), splitmix(&mut x), splitmix(&mut x)], buf: 0, left: 0 }
    }
    fn next64(&mut self) -> u64 {
        let r = self.s[0].wrapping_add(self.s[3]).rotate_left(23).wrapping_add(self.s[0]);
        let t = self.s[1] << 17;
        self.s[2] ^= self.s[0]; self.s[3] ^= self.s[1]; self.s[1] ^= self.s[2]; self.s[0] ^= self.s[3];
        self.s[2] ^= t; self.s[3] = self.s[3].rotate_left(45);
        r
    }
    fn cmd(&mut self) -> u8 {
        if self.left == 0 { self.buf = self.next64() >> 1; self.left = 21; }
        let c = (self.buf & 7) as u8; self.buf >>= 3; self.left -= 1; c
    }
}

// returns the number of commands read (capped at limit+1)
fn run(rng: &mut Rng, limit: usize, unmatched_jumps: bool) -> usize {
    let mut cmds: Vec<u8> = Vec::new();
    let mut back: Vec<usize> = Vec::new(); // for ']': position after the matching '[' (usize::MAX if unmatched)
    let mut open: Vec<usize> = Vec::new();
    let mut fwd: Vec<usize> = Vec::new(); // for '[': position after the matching ']' once known, else usize::MAX
    let (mut pc, mut head, mut cells) = (0usize, 0usize, [0u8; 4]);
    let mut saved = (pc, head, cells);
    let (mut power, mut lam) = (1u64, 0u64);
    macro_rules! read_one {
        () => {{
            let p = cmds.len();
            let c = rng.cmd();
            let mut b = usize::MAX;
            if c == 4 { open.push(p); }
            if c == 5 {
                if let Some(q) = open.pop() { b = q + 1; fwd[q] = p + 1; }
            }
            cmds.push(c); back.push(b); fwd.push(usize::MAX);
        }};
    }
    loop {
        if cmds.len() > limit { return cmds.len(); }
        if pc == cmds.len() {
            read_one!();
            saved = (pc, head, cells); power = 1; lam = 0;
        }
        match cmds[pc] {
            0 => { cells[head] = (cells[head] + 1) & 15; pc += 1; }
            1 => { cells[head] = (cells[head] + 15) & 15; pc += 1; }
            2 => { head = (head + 1) & 3; pc += 1; }
            3 => { head = (head + 3) & 3; pc += 1; }
            4 => {
                if cells[head] == 0 {
                    // scan forward for the matching ']', reading as needed
                    while fwd[pc] == usize::MAX {
                        if cmds.len() > limit { return cmds.len(); }
                        read_one!();
                        saved = (usize::MAX, 0, [0; 4]); power = 1; lam = 0; // new commands: restart the cycle detection
                    }
                    pc = fwd[pc];
                } else { pc += 1; }
            }
            5 => {
                if cells[head] != 0 {
                    if back[pc] != usize::MAX { pc = back[pc]; }
                    else if unmatched_jumps { pc = 0; }
                    else { pc += 1; }
                } else { pc += 1; }
            }
            6 => { pc += 1; }
            _ => { return cmds.len(); }
        }
        lam += 1;
        if (pc, head, cells) == saved { return cmds.len(); } // a loop for ever: no more commands will be read
        if lam == power { saved = (pc, head, cells); power *= 2; lam = 0; }
    }
}

fn main() {
    let a: Vec<String> = env::args().collect();
    let n: u64 = a[1].parse().unwrap();
    let seed: u64 = a[2].parse().unwrap();
    let limit: usize = a[3].parse().unwrap();
    for (name, flag) in [("A (unmatched ']' jumps to command 0)", true), ("B (unmatched ']' does nothing)", false)] {
        let mut rng = Rng::new(seed);
        let thresholds = [32usize, 128, 512, 2048, 8192];
        let mut over = [0u64; 5];
        for _ in 0..n {
            let r = run(&mut rng, limit, flag);
            for (i, t) in thresholds.iter().enumerate() {
                if r > *t && *t <= limit { over[i] += 1; }
            }
        }
        print!("variant {}: {} tapes, seed {}: fraction that read more than", name, n, seed);
        for (i, t) in thresholds.iter().enumerate() {
            if *t <= limit { print!("  {} commands: {:.4}%", t, 100.0 * over[i] as f64 / n as f64); }
        }
        println!();
    }
}
