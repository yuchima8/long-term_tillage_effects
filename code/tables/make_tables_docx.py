"""Writes code/tables/Updated_tables_all_sample.docx: manuscript Tables S1-S9
rebuilt from the all-sample calibrated run (table_data.json, made by make_table_data.R).
The .docx is assembled from raw WordprocessingML because no docx library is installed."""
import json
import zipfile
from pathlib import Path
from xml.sax.saxutils import escape

HERE = Path(__file__).resolve().parent
DATA = json.loads((HERE / "table_data.json").read_text())
import argparse
_ap = argparse.ArgumentParser()
_ap.add_argument("--only", default="", help="comma-separated tables, e.g. S7,S8 (default: all, with the summary pages)")
_ap.add_argument("--out", default="Updated_tables_all_sample.docx")
_args = _ap.parse_args()
ONLY = [k.strip() for k in _args.only.split(",") if k.strip()]
OUT = HERE / _args.out

FONT = "Times New Roman"
TEXT_W = 9360  # US Letter, 1" margins, in DXA
SHARE = DATA["meta"]["early_share"]

# ---------------------------------------------------------------- XML helpers
def run(text, bold=False, italic=False, size=None, sup=False):
    props = ""
    if bold:
        props += "<w:b/>"
    if italic:
        props += "<w:i/>"
    if size:
        props += f'<w:sz w:val="{size}"/><w:szCs w:val="{size}"/>'
    if sup:
        props += '<w:vertAlign w:val="superscript"/>'
    rpr = f"<w:rPr>{props}</w:rPr>" if props else ""
    return f'<w:r>{rpr}<w:t xml:space="preserve">{escape(text)}</w:t></w:r>'


def para(runs, style=None, align=None, keep_next=False, after=None, before=None, numbered=False):
    ppr = ""
    if style:
        ppr += f'<w:pStyle w:val="{style}"/>'
    if keep_next:
        ppr += "<w:keepNext/>"
    if numbered:
        ppr += '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="1"/></w:numPr>'
    if after is not None or before is not None:
        ppr += f'<w:spacing w:before="{before or 0}" w:after="{after or 0}"/>'
    if align:
        ppr += f'<w:jc w:val="{align}"/>'
    if not runs.startswith("<w:r"):  # plain text, not already-built runs
        runs = run(runs)
    return f"<w:p><w:pPr>{ppr}</w:pPr>{runs}</w:p>"


def r2_runs(text, size, bold=False):
    """Render 'R2' as R with superscript 2 inside table cells."""
    if "R2" not in text:
        return run(text, bold=bold, size=size)
    head, tail = text.split("R2", 1)
    return run(head + "R", bold=bold, size=size) + run("2", bold=bold, size=size, sup=True) + run(tail, bold=bold, size=size)


def cell(text, width, size, bold=False, align="center", span=1, top=False, bottom=False):
    borders = ""
    if top or bottom:
        borders = "<w:tcBorders>"
        if top:
            borders += '<w:top w:val="single" w:sz="8" w:space="0" w:color="000000"/>'
        if bottom:
            borders += '<w:bottom w:val="single" w:sz="8" w:space="0" w:color="000000"/>'
        borders += "</w:tcBorders>"
    grid = f'<w:gridSpan w:val="{span}"/>' if span > 1 else ""
    p = (f'<w:p><w:pPr><w:spacing w:before="20" w:after="20"/><w:jc w:val="{align}"/></w:pPr>'
         f"{r2_runs(text, size, bold)}</w:p>")
    return (f'<w:tc><w:tcPr><w:tcW w:w="{width}" w:type="dxa"/>{grid}{borders}'
            f'<w:vAlign w:val="center"/></w:tcPr>{p}</w:tc>')


def table(header, rows, widths, size=18, merges=(), section_rows=()):
    """Three-line academic table: rule above and below the header, rule under the last row.
    merges: (header_row, col, span) for spanning header cells.
    section_rows: indices of body rows that get a rule above (e.g. fit statistics)."""
    assert sum(widths) <= TEXT_W, (sum(widths), TEXT_W)
    grid = "".join(f'<w:gridCol w:w="{w}"/>' for w in widths)
    out = []
    span_at = {(r, c): s for r, c, s in merges}
    for hi, hrow in enumerate(header):
        cells, c = [], 0
        while c < len(hrow):
            s = span_at.get((hi, c), 1)
            w = sum(widths[c:c + s])
            under = hi == len(header) - 1 or s > 1
            cells.append(cell(hrow[c], w, size, bold=True, align="left" if c == 0 else "center",
                              span=s, top=hi == 0, bottom=under))
            c += s
        out.append('<w:tr><w:trPr><w:tblHeader/><w:cantSplit/></w:trPr>' + "".join(cells) + "</w:tr>")
    for ri, row in enumerate(rows):
        last = ri == len(rows) - 1
        top = ri in section_rows
        cells = [cell(v, widths[c], size, align="left" if c == 0 else "center", top=top, bottom=last)
                 for c, v in enumerate(row)]
        out.append("<w:tr><w:trPr><w:cantSplit/></w:trPr>" + "".join(cells) + "</w:tr>")
    tblpr = (f'<w:tblPr><w:tblW w:w="{sum(widths)}" w:type="dxa"/><w:jc w:val="center"/>'
             '<w:tblLayout w:type="fixed"/>'
             '<w:tblCellMar><w:left w:w="72" w:type="dxa"/><w:right w:w="72" w:type="dxa"/></w:tblCellMar>'
             "</w:tblPr>")
    return f"<w:tbl>{tblpr}<w:tblGrid>{grid}</w:tblGrid>{''.join(out)}</w:tbl>"


def caption(label, text):
    return para(run(label + " ", bold=True) + run(text), style="Caption", keep_next=True)


def spacer():
    return para("", after=240)


# ---------------------------------------------------------------- captions (from Tillage_1101.docx)
NOTE = "Standard errors are clustered by county and observations are weighted by field area. *** p < 0.001, ** p < 0.01, * p < 0.05."
LINEAR = ("estimated using a two-way fixed-effects panel regression (field and year fixed effects). "
          "Coefficients are also expressed as percentage effects (pct) on yield, with corresponding 95% confidence intervals (CI). ")
CUM = "The treatment is the cumulative number of low-till years and the sample retains fields that reverted to conventional tillage. "


def wx_caption(crop, n):
    return (f"Summary of weather-binned estimates of the effect of low-till duration on log-transformed {crop} yields in the "
            "panel regression model using two-way fixed effects (field and year). For each focal weather variable, observations "
            "are assigned to low (bottom quartile), middle (middle half) and high (top quartile) bins, and the remaining weather "
            "variables enter additively as controls. Coefficients give the effect per additional year of continuous low till, "
            "evaluated at the median of each bin. GDD and EDD are in degree days (°C-days) and PPT is in millimetres (mm). "
            f"Bin sample sizes are {n[0]}, {n[1]} and {n[2]} million observations for the low, middle and high bins respectively. "
            + NOTE)


CAPTIONS = {
    "S1": "Summary of coefficients from the linear model for continued low-till adoption on log-transformed corn yields " + LINEAR + NOTE,
    "S2": "Summary of coefficients from the linear model for continued low-till adoption on log-transformed soybean yields " + LINEAR + NOTE,
    "S3": ("Summary of coefficients on different durations of low-till adoption on the logarithm of crop yields in the panel "
           "regression model using two-way fixed effects (field and year). The reference category is high-till field-years with "
           "no prior low-till adoption. " + NOTE),
    "S4": "Summary of coefficients from the linear model for cumulative low-till adoption on log-transformed corn yields " + LINEAR.split(". ")[0] + ". " + CUM + LINEAR.split(". ", 1)[1] + NOTE,
    "S5": "Summary of coefficients from the linear model for cumulative low-till adoption on log-transformed soybean yields " + LINEAR.split(". ")[0] + ". " + CUM + LINEAR.split(". ", 1)[1] + NOTE,
    "S6": ("Summary of coefficients on different cumulative durations of low-till adoption on the logarithm of crop yields in the "
           "panel regression model using two-way fixed effects (field and year). The reference category is field-years with no "
           "prior low-till adoption. " + NOTE),
    "S7": wx_caption("corn", DATA["S7"]["bin_n"]),
    "S8": wx_caption("soybean", DATA["S8"]["bin_n"]),
    "S9": ("The observed weather conditions in the 2000s (2000-2009), the 2010s (2010-2019) and 2012, and projected weather in "
           "the 2030s (2030-2039) under SSP5-8.5, as used in the scenario analysis. Values are county means across the study area."),
}

# ---------------------------------------------------------------- key changes vs. the manuscript
def pct(b):
    import math
    return f"{100 * math.expm1(b):.2f}%"


def find(tab, label, col=1):
    for r in DATA[tab]["rows"]:
        if r[0] == label:
            return r[col]
    raise KeyError(label)


def num(s):
    return float(s.rstrip("*").replace(",", ""))


def wx_high_edd(tab):
    rows = DATA[tab]["rows"]
    i = [k for k, r in enumerate(rows) if r[0] == "EDD, Jun-Sep"][0]
    return rows[i + 2][5]


KEY = [
    ("Corn, per year of continuous low till (S1)", "0.1986%", find("S1", "Low-till duration", 3)),
    ("Soybean, per year of continuous low till (S2)", "0.1592%", find("S2", "Low-till duration", 3)),
    ("Corn, 20+ years of continuous low till (S3)", pct(0.041075), pct(num(find("S3", "20+ years", 1)))),
    ("Soybean, 20+ years of continuous low till (S3)", pct(0.031440), pct(num(find("S3", "20+ years", 3)))),
    ("Corn, per cumulative low-till year (S4)", "0.1796%", find("S4", "Cumulative low-till years", 3)),
    ("Soybean, per cumulative low-till year (S5)", "0.1555%", find("S5", "Cumulative low-till years", 3)),
    ("Corn, per year in high-EDD years (S7)", "0.296%", wx_high_edd("S7")),
    ("Soybean, per year in high-EDD years (S8)", "0.365%", wx_high_edd("S8")),
    ("Corn observations, continuous models (S1)", "22,970,456", find("S1", "Observations")),
    ("Soybean observations, continuous models (S2)", "20,753,599", find("S2", "Observations")),
]

# ---------------------------------------------------------------- document body
body = []
body.append(para(run("Updated supplementary tables: calibrated tillage data, all fields"), style="Title"))
body.append(para(
    "These tables replace Tables S1-S9 in Tillage_1101.docx. They are estimated on the calibrated field-year panel "
    "(processed_smooth_1999_2023_calibrated) and keep the fields that were already low till in 1999 or in 1999-2000 "
    f"({SHARE[0]}% of corn and {SHARE[1]}% of soybean fields in the regression sample). Model specifications, fixed effects, "
    "weights and clustering are unchanged. Captions follow the manuscript; only sample-dependent numbers were updated."))

body.append(para(run("Key estimates: manuscript vs. updated"), style="Heading1"))
body.append(table([["Estimate (% yield effect)", "Tillage_1101", "Updated"]],
                  [list(k) for k in KEY], [5160, 2100, 2100], size=20, section_rows=(8,)))

body.append(para(run("Text that needs updating with these tables"), style="Heading1"))
for t in [
    ("Data section: the sentence saying fields classified as low till in the first two years were excluded and made up "
     f"less than 2% of the dataset. After calibration these fields are {SHARE[0]}% (corn) and {SHARE[1]}% (soybean) "
     "of the regression sample, and they are now kept. Their duration is counted from 1999, so it is left-censored. In the "
     "linear models the field fixed effect absorbs any constant pre-1999 duration, so the estimate does not change if "
     "they are assumed to have 3, 5 or 10 years of low till before 1999."),
    ("Fig. S2 (robustness to including pre-1999 adopters) is now the main analysis. The robustness check becomes "
     "dropping those fields: corn 0.197% and soybean 0.155% per year."),
    ("Table S9: the 2035s row in Tillage_1101 was the SSP2-4.5 projection of the original 30-model ensemble. It now shows "
     "SSP5-8.5 from the cleaned 27-model ensemble used in the scenario analysis (Fig. 5, Figs. S12-S13)."),
    ("Bin ranges in Tables S7-S8 are the minimum and maximum of each bin in the new sample, so they shift slightly."),
]:
    body.append(para(run(t), numbered=True))

W_LIN = [2760, 1500, 1300, 1400, 2400]
W_BIN = [2160, 1800, 1800, 1800, 1800]
W_WX = [1450, 700, 1350, 1450, 1250, 1210, 1950]
W_S9 = [1860, 1500, 1500, 1500, 1500, 1500]

if ONLY:  # short document with the requested tables only
    body = [para(run("Updated Tables " + " and ".join(ONLY) + ": calibrated tillage data, all fields"), style="Title"),
            para("Estimated on the calibrated field-year panel (processed_smooth_1999_2023_calibrated), keeping the fields that "
                 f"were already low till in 1999 or in 1999-2000 ({SHARE[0]}% of corn and {SHARE[1]}% of soybean fields). "
                 "Model specification, fixed effects, weights and clustering are unchanged; captions follow the manuscript "
                 "and only the sample-dependent numbers (bin sample sizes, bin ranges and estimates) were updated.")]
for key in (ONLY or ["S1", "S2", "S3", "S4", "S5", "S6", "S7", "S8", "S9"]):
    t = DATA[key]
    if key == "S1" and not ONLY:
        body.append('<w:p><w:pPr><w:pStyle w:val="Heading1"/><w:pageBreakBefore/></w:pPr>'
                    + run("Supplementary tables") + "</w:p>")
    else:
        body.append(spacer())
    body.append(caption(f"Table {key}.", CAPTIONS[key]))
    if key in ("S1", "S2", "S4", "S5"):
        body.append(table(t["header"], t["rows"], W_LIN, section_rows=(len(t["rows"]) - 3,)))
    elif key in ("S3", "S6"):
        body.append(table(t["header"], t["rows"], W_BIN, merges=((0, 1, 2), (0, 3, 2)),
                          section_rows=(5, len(t["rows"]) - 3)))
    elif key in ("S7", "S8"):
        body.append(table(t["header"], t["rows"], W_WX, size=17, section_rows=(3, 6, 9, 12)))
    else:
        body.append(table(t["header"], t["rows"], W_S9))

sect = ('<w:sectPr><w:pgSz w:w="12240" w:h="15840"/>'
        '<w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="720" w:footer="720" w:gutter="0"/>'
        "</w:sectPr>")
NS = ('xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"')
document = f'<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document {NS}><w:body>{"".join(body)}{sect}</w:body></w:document>'

styles = f"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="{FONT}" w:hAnsi="{FONT}" w:eastAsia="{FONT}" w:cs="{FONT}"/>
<w:sz w:val="22"/><w:szCs w:val="22"/><w:lang w:val="en-US"/></w:rPr></w:rPrDefault>
<w:pPrDefault><w:pPr><w:spacing w:after="120" w:line="264" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>
<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style>
<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:basedOn w:val="Normal"/><w:qFormat/>
<w:pPr><w:spacing w:before="0" w:after="240"/></w:pPr><w:rPr><w:rFonts w:ascii="{FONT}" w:hAnsi="{FONT}"/><w:b/><w:sz w:val="32"/><w:szCs w:val="32"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/>
<w:pPr><w:keepNext/><w:spacing w:before="240" w:after="120"/><w:outlineLvl w:val="0"/></w:pPr>
<w:rPr><w:rFonts w:ascii="{FONT}" w:hAnsi="{FONT}"/><w:b/><w:sz w:val="26"/><w:szCs w:val="26"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Caption"><w:name w:val="caption"/><w:basedOn w:val="Normal"/><w:qFormat/>
<w:pPr><w:keepNext/><w:spacing w:before="0" w:after="120"/><w:jc w:val="both"/></w:pPr><w:rPr><w:sz w:val="20"/><w:szCs w:val="20"/></w:rPr></w:style>
<w:style w:type="table" w:default="1" w:styleId="TableNormal"><w:name w:val="Normal Table"/>
<w:tblPr><w:tblInd w:w="0" w:type="dxa"/><w:tblCellMar><w:top w:w="0" w:type="dxa"/><w:left w:w="108" w:type="dxa"/>
<w:bottom w:w="0" w:type="dxa"/><w:right w:w="108" w:type="dxa"/></w:tblCellMar></w:tblPr></w:style>
</w:styles>"""

numbering = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:numbering xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:abstractNum w:abstractNumId="0"><w:multiLevelType w:val="singleLevel"/>
<w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="decimal"/><w:lvlText w:val="%1."/><w:lvlJc w:val="left"/>
<w:pPr><w:ind w:left="360" w:hanging="360"/></w:pPr></w:lvl></w:abstractNum>
<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>
</w:numbering>"""

content_types = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
<Override PartName="/word/numbering.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml"/>
<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>
</Types>"""

rels = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>
</Relationships>"""

doc_rels = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/numbering" Target="numbering.xml"/>
</Relationships>"""

core = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties"
 xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>Updated supplementary tables (all fields)</dc:title></cp:coreProperties>"""

with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("[Content_Types].xml", content_types)
    z.writestr("_rels/.rels", rels)
    z.writestr("word/_rels/document.xml.rels", doc_rels)
    z.writestr("word/document.xml", document)
    z.writestr("word/styles.xml", styles)
    z.writestr("word/numbering.xml", numbering)
    z.writestr("docProps/core.xml", core)
print("wrote", OUT)
