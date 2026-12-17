"""Make the two paginated, indexed research volumes from the stand-alone notes."""
import io,sys,re
from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.pdfbase.pdfmetrics import stringWidth
from pypdf import PdfReader,PdfWriter
from pypdf.annotations import Link
from manifest import main,extra,groups,base,name

W,H=612,792
ink='#142739'
teal='#006961'
gray='#3B5366'
pale='#B8CDCF'
mint='#E7F5F1'
cream='#FAF9F5'
copper='#A44D2A'
muted='#506879'
he='Helvetica'
hb='Helvetica-Bold'
serif='Times-Roman'
bold='Times-Bold'
def label(c,x,y,s,face=he,size=10,color=ink,align='left'):
    c.setFillColor(HexColor(color))
    c.setFont(face,size)
    {'left':c.drawString,'center':c.drawCentredString,'right':c.drawRightString}[align](x,y,s)

def span(c,x,y,w,s,face=he,size=10,leading=14,color=ink):
    lines=['']
    for word in s.split(' '):
        test=(lines[-1]+' '+word).strip()
        if stringWidth(test,face,size)>w:
            lines.append(word)
        else:
            lines[-1]=test
    for l in lines:
        label(c,x,y,l,face,size,color)
        y-=leading
    return y
def rule(c,y,x=72,xx=540,color=pale,width=.5):
    c.setStrokeColor(HexColor(color))
    c.setLineWidth(width)
    c.line(x,y,xx,y)
def shape(c,x,y,w,h,color):
    c.setFillColor(HexColor(color))
    c.rect(x,y,w,h,fill=1,stroke=0)

def cover(c,tech):
    shape(c,0,0,W,H,cream)
    shape(c,0,776,W,16,teal)
    label(c,61,719,'INDUCTIVE ARGUMENTS',hb,10,teal)
    label(c,551,719,'16 DECEMBER 2026',he,10,gray,'right')
    rule(c,705,61,551)
    title=(['What can an adversarial','inductive argument','establish?'] if not tech else
           ['Inductive arguments','Technical notes'])
    for j,s in enumerate(title):
        label(c,59,632-51*j,s,bold,43 if j!=1 or not tech else 40,teal if (j==len(title)-1) else ink)
    msg=('Debate, premise selection, verification and counterexamples. Each note develops one question and can be read independently.' if tech else
         'Games for uncertain premises, a public test that survives adversarial search, and the value of a competing explanation.')
    span(c,62,510 if tech else 474,446,msg,serif,16,21,gray)
    if not tech:
        # One observed prefix, two elementary geometric sources.
        pts=[(80,300),(152,300),(224,300),(296,300),(368,300),(493,350),(493,250)]
        for i,j in ((0,1),(1,2),(2,3),(3,4),(4,5),(4,6)):
            col=(teal if j==5 else copper if j==6 else '#8BAEA8')
            c.setStrokeColor(HexColor(col))
            c.setLineWidth(1.15)
            c.line(*pts[i],*pts[j])
        for j,(x,y) in enumerate(pts):
            col=(teal if j==5 else copper if j==6 else ink)
            c.setFillColor(HexColor(col if j>=5 else cream))
            c.setStrokeColor(HexColor(col))
            c.setLineWidth(1)
            c.circle(x,y,22 if j<5 else 24,fill=1,stroke=1)
            label(c,x,y-6,str([2,3,5,7,11,13,17][j]),bold,19,ink if j<5 else '#FFFFFF','center')
        label(c,61,168,'BOTH CONTINUATIONS COME FROM PLANE CUBICS',hb,9,teal)
        span(c,61,147,473,'Change one sign in the equation and the sixth prime of smooth reduction changes from 13 to 17. Chapter B works out exactly what the observed prefix tells us.',he,10.5,14,gray)
    else:
        label(c,61,401,'THREE ENTRY POINTS',hb,10,teal)
        for y,sec,heading,s in [(363,'01','When the skeptic is a learned generator','What would it mean to train it successfully?'),
            (291,'08','When the prover has seen all the data','What do adaptive public probes buy the verifier?'),
            (219,'20','When the shortest argument is misleading','Can it still reveal enough to recover the answer?')]:
            label(c,62,y,sec,hb,13,teal)
            label(c,106,y,heading,bold,16)
            label(c,106,y-18,s,he,11,gray)
        span(c,61,135,468,'These are working derivations. The index and PDF outline provide direct access to each topic. Page references within a note use its own local numbering.',he,10,14,gray)
    rule(c,94,61,551)
    label(c,61,67,'RESEARCH REPORT' if not tech else 'TECHNICAL COMPANION',hb,9,teal)
    label(c,551,67,'Contents    /    02',he,10,gray,'right')
    c.showPage()


descriptions = [
 'What the shorter-program objection rules out and what can survive it.',
 'An example with two curves, a sharp probability bound and a longer sieve.',
 'Local moves, a reverse probability argument and the exact finite-game value.',
 'A rank bound, an adversarial counterexample and the cost of public tests.',
 'One label with two opposing reasons. Exponentially many with one.',
 'A guessing game for bounding the risk of an unobserved intervention.',
 'How to include the uncertainty of authorization in a global risk bound.',
 'Related work, methodological limits and a proposed experiment.',
]
def index(c,tech,rows,offsets,pg,links):
    label(c,62,733,'INDUCTIVE ARGUMENTS',hb,9,teal)
    label(c,548,733,'CONTENTS' if not tech else f'TECHNICAL NOTES    /    {pg} OF 2',he,9,gray,'right')
    rule(c,720,62,548)
    label(c,60,665,'Contents' if not tech else ('Debate and evidence' if pg==1 else 'Information and inference'),bold,30)
    if not tech:
        for j,(code,slug,rel,title,n) in enumerate(rows):
            y=610-j*61
            label(c,63,y,code,hb,12,teal)
            label(c,98,y,title,bold,15.2,ink)
            label(c,98,y-17,descriptions[j],he,9.7,gray)
            label(c,545,y,str(1+offsets[code]),hb,11,teal,'right')
            rule(c,y-32,62,548)
            links.append((1,(60,y-29,550,y+16),offsets[code]))
        span(c,62,119,480,'Chapter references such as C.3 mean the third page of chapter C. A reference to a page without a letter is local to its chapter. Click the page header to return here.',he,10,14,gray)
    else:
        y=620
        for first,last,subtitle in (groups[:3] if pg==1 else groups[3:]):
            label(c,62,y,subtitle,hb,11,teal)
            y-=29
            for code,slug,rel,title,n in rows[first:last]:
                label(c,62,y,code,he,10,muted)
                label(c,93,y,title,serif,13.2)
                label(c,548,y,str(1+offsets[code]),hb,10,teal,'right')
                links.append((pg,(60,y-8,550,y+14),offsets[code]))
                rule(c,y-10,62,548)
                y-=29
            y-=18
        copy=('Notes 01–03 use two different protocols. The first commits to reverse probabilities. The others charge for describing how to reconstruct a transcript.' if pg==1 else
              'Notes 13–17 give alternative proofs and refinements under different distributional assumptions. Note 19 restates the main report’s calibration argument before developing extensions.')
        span(c,62,min(154,y+10),483,copy,he,10,14,gray)
    rule(c,80,62,548)
    label(c,62,56,'Select a chapter to go to its first page.',he,9,gray)
    label(c,548,56,str(1+pg).zfill(2),hb,9,teal,'right')
    c.showPage()

def heading(c,tech,row,n,page,end):
    code,slug,rel,title,num=row
    label(c,71,750,('TECHNICAL NOTES' if tech else 'INDUCTIVE ARGUMENTS')+'    /    '+code,hb,8.5,teal)
    label(c,541,750,title,he,9,gray,'right')
    rule(c,741,71,541)
    label(c,71,36,f"{'Note' if tech else 'Chapter'} {code}     /     {n} of {num}",he,8.5,gray)
    label(c,541,36,f"{page}     /     {end}",he,8.5,gray,'right')
    c.showPage()

def headings(row):
    data=(base/'source'/(name(row)+'.tex')).read_text()
    lines=[]
    for line in data.splitlines():
        if not line.startswith(r'\hd{'):continue
        l=line.strip()[4:-1].split('}{')[-1]
        l=l.replace(r'\%','%').replace(r'\lambda','lambda').replace('$','').replace('--','–')
        l=re.sub('^[0-9]+[.] ','',l)
        lines.append(l)
    if len(lines)==row[-1]-1: lines.insert(0,row[3])
    assert len(lines)==row[-1],row
    return lines


def bind(tech,out):
    rows=extra if tech else main
    title='Inductive arguments — Technical notes' if tech else 'What can an adversarial inductive argument establish?'
    paper='Induction-Technical-Notes.pdf' if tech else 'Inductive-Arguments.pdf'
    front=3 if tech else 2
    start=front
    offsets={}
    for row in rows:
        offsets[row[0]]=start
        start+=row[-1]
    total=start
    writer=PdfWriter()
    links=[(0,(48,40,566,100),1)]
    buff=io.BytesIO()
    c=canvas.Canvas(buff,pagesize=(W,H),pageCompression=1)
    cover(c,tech)
    if tech:
        for y,sect in [(363,'01'),(291,'08'),(219,'20')]:
            links.append((0,(55,y-24,550,y+15),offsets[sect]))
    for i in range(1,front):
        index(c,tech,rows,offsets,i,links)
    for row in rows:
        for i in range(row[-1]):
            heading(c,tech,row,i+1,1+offsets[row[0]]+i,total)
    c.save()
    overlay=PdfReader(buff)
    for i in range(front):
        writer.add_page(overlay.pages[i])
        writer.add_outline_item(['Title','Contents','Contents, part two'][i],i)
    for row in rows:
        code,slug,rel,label,n=row
        num=offsets[code]
        assert len(writer.pages)==num
        file=base/'build'/(name(row)+'.pdf')
        reader=PdfReader(file)
        assert len(reader.pages)==n,(code,len(reader.pages),n)
        for i,pg in enumerate(reader.pages):
            page=writer.add_page(pg)
            assert abs(float(page.mediabox.height)-792)<.01
            page.merge_page(overlay.pages[num+i])
            page.compress_content_streams()
            links.append((num+i,(53,740,565,765),1 if not tech or int(code)<10 else 2))
        dest=writer.add_outline_item(f'{code}   {label}',num,bold=True,is_open=False)
        for i,tit in enumerate(headings(row)):
            writer.add_outline_item(f'{code}.{i+1}   {tit}',num+i,parent=dest)
        print(paper,code,num+1,'-',num+n,flush=True)
    for src,rect,dst in links:
        writer.add_annotation(src,Link(rect=rect,target_page_index=dst))
    writer.add_metadata({'/Title':title,'/Author':'OpenAI','/Subject':'Research notes on adversarial verification and inductive reasoning'})
    out.mkdir(exist_ok=True,parents=True)
    writer.write(out/paper)
    print('Completed',paper,file=sys.stderr)
if __name__=='__main__':
    out=Path(sys.argv[2]) if len(sys.argv)>2 else base
    if sys.argv[1] in ['main','all']:bind(False,out)
    if sys.argv[1] in ['extra','all']:bind(True,out)

