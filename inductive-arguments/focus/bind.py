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
    shape(c,0,776,W,16,ink)
    label(c,61,719,'ADVERSARIAL PREDICTION',hb,10,teal)
    label(c,551,719,'16 DECEMBER 2026',he,10,gray,'right')
    rule(c,705,61,551)
    label(c,59,627,'Can a clever liar',bold,46,ink)
    label(c,59,576,'give away the answer?',bold,46,teal)
    span(c,62,514,455,'How to recover information from an opponent’s predictions even when the opponent lies about the conclusion.',serif,17,22,gray)
    label(c,62,403,'A PREDICTOR SAVES 300 BITS',hb,10,ink)
    # Split the evidence on the log scale, with bar labels.
    shape(c,62,356,432,28,teal)
    shape(c,494,356,48,28,copper)
    label(c,75,365,'270 bits from betting above the benchmark',hb,10,'#FFFFFF')
    label(c,518,365,'30',hb,10,'#FFFFFF','center')
    shape(c,62,312,48,28,teal)
    shape(c,110,312,432,28,copper)
    label(c,86,321,'30',hb,10,'#FFFFFF','center')
    label(c,123,321,'270 bits from betting below the benchmark',hb,10,'#FFFFFF')
    span(c,62,280,467,'The same total gain can point in opposite directions. One replay shows which bets paid for it. Chapter A gives the assumptions and the error bound.',he,11,15,gray)
    rule(c,187,61,551)
    span(c,62,160,462,'Start with N.1–N.3 for two short arguments that use no new labels. A.1–A.2 and G.1 show how to extract information from a predictor directly. L.2 discusses the next prime and M.1 covers public primality tests.',he,10.5,15,gray)
    label(c,61,67,'RESEARCH NOTE',hb,9,teal)
    label(c,551,67,'Contents    /    02',he,10,gray,'right')
    c.showPage()
descriptions=[
    'The replay rule, its sharp exponent and an example where a short hint helps.',
    'A test for each side, a proof of optimality and an allowance for exceptions.',
    'One experiment gives three different costs for checking the same claim.',
    'A matching lower bound, including the small-support regime.',
    'Two simulations, sharp constants and an exact graph formula.',
    'Rank the real observation among controls or pool the complete record.',
    'Use the same program to recover every coordinate without new labels.',
    'Pairwise assumptions suffice. The update is a local convex optimization.',
    'Independent arguments on many pairs and a fractional covering formula.',
    'No charge for a long defense. The cost is finding short examples again.',
    'Reliable arguments even when a predictor is wrong almost everywhere.',
    'What all subsequent proofs can use, and what 85 percent would require.',
    'The Solovay–Strassen and Miller–Rabin thresholds under adversarial search.',
    'A wrong answer can erase a pattern. Two checks have a sharp advantage over one.',
    'One hidden simulation protects an audit. A sharp cost for errors that depend on inputs.'
]
def index(c,tech,rows,offsets,pg,links):
    label(c,62,733,'ADVERSARIAL PREDICTION',hb,9,teal)
    label(c,548,733,'CONTENTS',he,9,gray,'right')
    rule(c,720,62,548)
    label(c,60,680,'Contents',bold,30)
    for j,(code,slug,rel,title,n) in enumerate(rows):
        y=645-j*36.5
        label(c,63,y,code,hb,11.5,teal)
        label(c,95,y,title,bold,14.1,ink)
        label(c,95,y-13,descriptions[j],he,9.6,gray)
        label(c,545,y,str(1+offsets[code]),hb,10.5,teal,'right')
        rule(c,y-20,62,548)
        links.append((1,(60,y-19,550,y+13),offsets[code]))
    span(c,62,88,480,'Chapters are self-contained except where indicated. A reference such as A.3 means the third page of chapter A. The headers link back to this index.',he,9.7,13,gray)
    label(c,62,48,'Select a chapter to go to its first page.',he,9,gray)
    label(c,548,48,'02',hb,9,teal,'right')
    c.showPage()

def heading(c,tech,row,n,page,end):
    code,slug,rel,title,num=row
    label(c,71,750,('TECHNICAL NOTES' if tech else 'ADVERSARIAL PREDICTION')+'    /    '+code,hb,8.5,teal)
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
    title='Inductive arguments — Technical notes' if tech else 'Can a clever liar give away the answer?'
    paper='Induction-Technical-Notes.pdf' if tech else 'Learning-from-a-Clever-Liar.pdf'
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

