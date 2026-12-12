#!/usr/bin/env python3
"""Build the three PDFs of this folder from their Markdown sources.

Needs pandoc and xelatex (TeX Live), with the fonts STIX Two Text, STIX Two Math and Menlo.
Run from this folder:  python3 build.py

Unicode mathematical symbols in the prose are wrapped in \\ensuremath{...} so that
xelatex takes them from the math font; inside $...$ spans they become bare commands,
and inside inline code spans they are left alone.
Code fences are split off first, over the whole document, so that fence parity is
never disturbed by the inline-math split.
"""
import json, os, re, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))

SYM = {
    '→': r'\rightarrow', '←': r'\leftarrow', '↔': r'\leftrightarrow', '⇒': r'\Rightarrow',
    '⇐': r'\Leftarrow', '⇔': r'\Leftrightarrow', '⟺': r'\Longleftrightarrow',
    '⟹': r'\Longrightarrow', '⟷': r'\longleftrightarrow', '↦': r'\mapsto',
    '⇝': r'\rightsquigarrow', '⇀': r'\rightharpoonup', '↪': r'\hookrightarrow', '↓': r'\downarrow',
    '≈': r'\approx', '≤': r'\le', '≥': r'\ge', '≠': r'\ne', '≡': r'\equiv', '≢': r'\not\equiv',
    '≅': r'\cong', '≍': r'\asymp', '∼': r'\sim', '≃': r'\simeq', '≲': r'\lesssim', '≳': r'\gtrsim',
    '≷': r'\gtrless', '≪': r'\ll', '≫': r'\gg', '⪯': r'\preceq', '≟': r'\stackrel{?}{=}',
    '∞': r'\infty', '√': r'\surd', '×': r'\times', '∫': r'\int', '∂': r'\partial', '∏': r'\prod',
    '∑': r'\sum', '∇': r'\nabla', '∈': r'\in', '∉': r'\notin', '∋': r'\ni', '∅': r'\emptyset',
    '⊊': r'\subsetneq', '⊂': r'\subset', '⊆': r'\subseteq', '⊇': r'\supseteq', '⊃': r'\supset',
    '⊄': r'\not\subset', '∧': r'\wedge', '∨': r'\vee', '∀': r'\forall', '∃': r'\exists',
    '⊨': r'\models', '⊭': r'\nvDash', '⊩': r'\Vdash', '⊢': r'\vdash', '⊬': r'\nvdash',
    '∤': r'\nmid', '⊕': r'\oplus', '⊗': r'\otimes', '⋆': r'\star', '⋉': r'\ltimes', '∝': r'\propto',
    '⋯': r'\cdots', '⊥': r'\perp', '∪': r'\cup', '∩': r'\cap', '⋂': r'\bigcap', '⋀': r'\bigwedge',
    '∖': r'\setminus', '∘': r'\circ', '▷': r'\rhd', '≀': r'\wr', '∎': r'\blacksquare',
    'ℵ': r'\aleph', 'ℓ': r'\ell', '∆': r'\Delta', '⟨': r'\langle', '⟩': r'\rangle', '♮': r'\natural',
    '‖': r'\|', '⌈': r'\lceil', '⌉': r'\rceil', '⌊': r'\lfloor', '⌋': r'\rfloor',
    '⌜': r'\ulcorner', '⌝': r'\urcorner',
    'ℚ': r'\mathbb{Q}', 'ℕ': r'\mathbb{N}', 'ℝ': r'\mathbb{R}', 'ℂ': r'\mathbb{C}', 'ℤ': r'\mathbb{Z}',
    '𝔽': r'\mathbb{F}', '𝔉': r'\mathfrak{F}', '𝒳': r'\mathcal{X}',
    '𝜌': r'\rho', '𝜀': r'\varepsilon',
    'ₙ': '_{n}', 'ᵢ': '_{i}', 'ⱼ': '_{j}', 'ᵏ': '^{k}', 'ⁿ': '^{n}', 'ᵀ': '^{T}',
    '⁺': '^{+}', '⁻': '^{-}',
}


def convert_prose(s):
    out = []
    for seg in re.split(r'(`[^`\n]+`|\$[^$\n]*\$)', s):
        if len(seg) > 1 and seg.startswith('`') and seg.endswith('`'):
            pass  # inline code: leave as typed (the mono font carries these glyphs)
        elif len(seg) > 1 and seg.startswith('$') and seg.endswith('$'):
            for k, v in SYM.items():
                seg = seg.replace(k, v + ' ')
        else:
            for k, v in SYM.items():
                seg = seg.replace(k, '`\\ensuremath{' + v + '}`{=latex}')
        out.append(seg)
    return ''.join(out)


def to_tex_markdown(text):
    text = text.replace('−', '-')
    chunks = text.split('```')
    if len(chunks) % 2 == 0:
        sys.exit('unbalanced code fences')
    for i in range(0, len(chunks), 2):
        chunks[i] = convert_prose(chunks[i])
    return '```'.join(chunks)


DOCS = [
    dict(src='paper/model-wise-thinking.md', pdf='paper/model-wise-thinking.pdf',
         abstract_end='**Preface on provenance.**', body_start='**Preface on provenance.**',
         toc_depth=2, header='paper/header.tex',
         meta=dict(title='Model-Wise Thinking in Mathematics',
                   subtitle="Heuristic models, their remits, and the reliability of reasoning with objects that don't behave like the ones you care about",
                   author='Claude Fable 5 (claude-fable-5)', date='2026-08-11')),
    dict(src='verification-protocols/report-1-verifying-heuristic-arguments.md',
         pdf='verification-protocols/report-1-verifying-heuristic-arguments.pdf',
         abstract_end='# 1. The question', body_start='# 1. The question', keep_preamble=True,
         toc_depth=2, header=None,
         meta=dict(title='Verifying Heuristic Arguments',
                   subtitle='Protocols that are harder to fool than to satisfy: a progress report',
                   author='Claude Fable 5 (claude-fable-5), for Kaarel Hänni', date='2026-08-15')),
    dict(src='verification-protocols/report-2-minimality-licensing.md',
         pdf='verification-protocols/report-2-minimality-licensing.pdf',
         abstract_end='# 1. The object', body_start='# 1. The object', keep_preamble=True,
         toc_depth=1, header=None,
         meta=dict(title='Minimality Licensing',
                   subtitle='Theorems, refutations, and the exact residual of the rival-search protocol — second progress report',
                   author='Claude Fable 5 (claude-fable-5), for Kaarel Hänni', date='2026-08-15')),
]


def build(doc):
    raw = open(os.path.join(HERE, doc['src']), encoding='utf-8').read()
    t = to_tex_markdown(raw)
    a = t.index('**Abstract.**')
    e = t.index(doc['abstract_end'])
    b = t.index(doc['body_start'])
    meta = dict(doc['meta'], abstract=t[a:e].replace('**Abstract.**', '', 1).strip())
    body = t[b:]
    if doc.get('keep_preamble'):
        # the paragraphs between the title line and the abstract (header line, dated updates)
        pre = t[:a].split('\n', 1)[1].strip()
        body = pre + '\n\n' + body
    with tempfile.TemporaryDirectory() as tmp:
        mdf, mf = os.path.join(tmp, 'body.md'), os.path.join(tmp, 'meta.json')
        open(mdf, 'w', encoding='utf-8').write(body)
        json.dump(meta, open(mf, 'w', encoding='utf-8'), ensure_ascii=False)
        cmd = ['pandoc', mdf, '--metadata-file=' + mf, '-o', os.path.join(HERE, doc['pdf']),
               '--pdf-engine=xelatex', '-V', 'mainfont=STIX Two Text', '-V', 'mathfont=STIX Two Math',
               '-V', 'monofont=Menlo', '-V', 'fontsize=11pt', '-V', 'geometry:margin=1in',
               '-V', 'colorlinks=true', '-V', 'linkcolor=NavyBlue',
               '--toc', '--toc-depth=%d' % doc['toc_depth']]
        if doc['header']:
            cmd += ['-H', os.path.join(HERE, doc['header'])]
        r = subprocess.run(cmd, capture_output=True, text=True)
    missing = r.stderr.count('Missing character')
    print('%-62s exit %d, missing glyphs %d' % (doc['pdf'], r.returncode, missing))
    if r.returncode or missing:
        print(r.stderr[-3000:])
    return r.returncode == 0 and missing == 0


if __name__ == '__main__':
    ok = all([build(d) for d in DOCS])
    sys.exit(0 if ok else 1)
