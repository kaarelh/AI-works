"""Add running titles, page numbers, and PDF outlines to the four short notes."""
from io import BytesIO
from pathlib import Path
import sys

from pypdf import PdfReader, PdfWriter
from reportlab.lib.colors import HexColor
from reportlab.pdfgen import canvas

NOTES = {
    "selection": (
        "How-Much-Should-We-Trust-a-Fitting-Explanation", "INDUCTIVE ARGUMENTS",
        ["Near misses", "Erasing a clue", "Finite evidence", "When the premise holds",
         "Strategic selection", "Learning and calibration", "Auditing estimates",
         "Competing estimates", "Fresh checks"]),
    "debate": (
        "Follow-the-Disagreement-to-One-Input", "CIRCUIT PROBABILITIES",
        ["A debate about a rare event", "Following a discrepancy", "Combining arguments",
         "Formats and limits", "Scored generators", "One-sided evidence",
         "Checking coverage", "Public randomness", "Conditional access"]),
    "argument": (
        "Learning-from-a-Misleading-Explanation", "ADVERSARIAL ARGUMENTS",
        ["A compression challenge", "Reusing the search procedure",
         "Symmetries and approximate identities", "One submitted predictor",
         "List decoding", "A limit to extraction", "Improving a baseline"]),
    "prem": (
        "Reusable-Inductive-Premises", "INDUCTIVE PREMISES",
        ["The verifier", "Statistical accounting", "Moment constraints", "A sieve example",
         "Local correction", "Repeated use", "Countermodels and experiments", "Related work"]),
}


def furniture(header, label, number, total):
    stream = BytesIO()
    c = canvas.Canvas(stream, pagesize=(612, 792))
    c.setFillColor(HexColor("#006961"))
    c.setFont("Helvetica-Bold", 8.5)
    c.drawString(72, 750, header)
    c.setFillColor(HexColor("#3B5366"))
    c.setFont("Helvetica", 9)
    c.drawRightString(540, 750, label)
    c.setStrokeColor(HexColor("#B8CDCF"))
    c.setLineWidth(.6)
    c.line(72, 741, 540, 741)
    c.setFont("Helvetica", 8.5)
    c.drawString(72, 35, "Research note     /     December 2026")
    c.drawRightString(540, 35, f"{number}    /    {total}")
    c.showPage()
    c.save()
    return PdfReader(stream).pages[0]


def bind(out):
    out.mkdir(parents=True, exist_ok=True)
    for key, (name, header, labels) in NOTES.items():
        source = PdfReader(Path(__file__).resolve().parent / "build" / (key + ".pdf"))
        if len(source.pages) != len(labels):
            raise ValueError(f"Unexpected page count in {key}.tex: {len(source.pages)}")
        writer = PdfWriter()
        writer.clone_document_from_reader(source)
        for i, label in enumerate(labels):
            writer.pages[i].merge_page(furniture(header, label, i + 1, len(labels)))
            writer.add_outline_item(label, i)
        writer.write(out / (name + ".pdf"))
        print(f"Completed {name}.pdf ({len(labels)} pages)")


if __name__ == "__main__":
    bind(Path(sys.argv[1]))
