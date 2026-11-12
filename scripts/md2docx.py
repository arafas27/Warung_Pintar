#!/usr/bin/env python3
"""Convert Proposal Markdown to Word (.docx)

Penggunaan:
    python3 md2docx.py                          # default: proposal WarungPandai
    python3 md2docx.py <input.md> [output.docx] # file lain
"""
import os
import re
import sys
from docx import Document
from docx.shared import Pt, Inches, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT

DEFAULT_INPUT = "/home/qruzeeta_prasna/projects/PBL/proposal/Proposal-PBL-WarungPandai.md"

if len(sys.argv) >= 2:
    INPUT = sys.argv[1]
    OUTPUT = sys.argv[2] if len(sys.argv) >= 3 else os.path.splitext(INPUT)[0] + ".docx"
else:
    INPUT = DEFAULT_INPUT
    OUTPUT = os.path.splitext(INPUT)[0] + ".docx"

doc = Document()

# Style defaults
style = doc.styles['Normal']
font = style.font
font.name = 'Calibri'
font.size = Pt(11)

with open(INPUT, 'r', encoding='utf-8') as f:
    lines = f.readlines()

i = 0
in_table = False
table_rows = []
in_code_block = False
code_lines = []

def flush_table():
    global in_table, table_rows
    if not table_rows:
        return
    # Filter out separator lines (|---|---|)
    data_rows = [r for r in table_rows if not all(set(c.strip()) <= set('-|: ') for c in r)]
    if not data_rows:
        in_table = False
        table_rows = []
        return
    cols = len(data_rows[0])
    table = doc.add_table(rows=len(data_rows), cols=cols)
    table.style = 'Light Grid Accent 1'
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    for ri, row in enumerate(data_rows):
        for ci, cell in enumerate(row):
            if ci < cols:
                cell_text = cell.strip().strip('*').strip()
                # Remove markdown bold
                cell_text = re.sub(r'\*\*(.*?)\*\*', r'\1', cell_text)
                table.rows[ri].cells[ci].text = cell_text
                # Bold header row
                if ri == 0:
                    for paragraph in table.rows[ri].cells[ci].paragraphs:
                        for run in paragraph.runs:
                            run.bold = True
    doc.add_paragraph()
    in_table = False
    table_rows = []

while i < len(lines):
    line = lines[i].rstrip('\n')

    # Code blocks
    if line.startswith('```'):
        if in_code_block:
            if code_lang == 'mermaid':
                # Mermaid tidak bisa dirender di Word -> beri keterangan
                p = doc.add_paragraph()
                run = p.add_run('[Diagram alur — buka versi Markdown di Obsidian untuk tampilan visual]')
                run.italic = True
                run.font.size = Pt(9)
                run.font.color.rgb = RGBColor(0x88, 0x88, 0x88)
            else:
                # Flush code block
                code_text = '\n'.join(code_lines)
                p = doc.add_paragraph()
                run = p.add_run(code_text)
                run.font.name = 'Consolas'
                run.font.size = Pt(9)
                run.font.color.rgb = RGBColor(0x33, 0x33, 0x33)
            code_lines = []
            code_lang = ''
            in_code_block = False
        else:
            flush_table()
            in_code_block = True
            code_lang = line.strip('`').strip().lower()
        i += 1
        continue

    if in_code_block:
        code_lines.append(line)
        i += 1
        continue

    # Table detection
    if '|' in line and line.strip().startswith('|'):
        cells = [c.strip() for c in line.strip().strip('|').split('|')]
        # Skip separator rows
        if all(set(c.strip()) <= set('-|: ') for c in cells):
            i += 1
            continue
        if not in_table:
            in_table = True
            table_rows = []
        table_rows.append(cells)
        i += 1
        continue
    else:
        flush_table()

    # Empty line
    if line.strip() == '':
        i += 1
        continue

    # Horizontal rule
    if line.strip() in ('---', '***', '___'):
        i += 1
        continue

    # Headings
    if line.startswith('# '):
        flush_table()
        h = doc.add_heading(line[2:].strip(), level=0)
        i += 1
        continue
    if line.startswith('## '):
        flush_table()
        h = doc.add_heading(line[3:].strip(), level=1)
        i += 1
        continue
    if line.startswith('### '):
        flush_table()
        h = doc.add_heading(line[4:].strip(), level=2)
        i += 1
        continue

    # Blockquote
    if line.startswith('> '):
        text = line[2:].strip()
        p = doc.add_paragraph()
        p.paragraph_format.left_indent = Inches(0.5)
        run = p.add_run(text)
        run.italic = True
        run.font.color.rgb = RGBColor(0x55, 0x55, 0x55)
        i += 1
        continue

    # Numbered list
    m = re.match(r'^(\d+)\.\s+(.*)', line)
    if m:
        text = m.group(2).strip()
        # Clean markdown
        text = re.sub(r'\*\*(.*?)\*\*', r'\1', text)
        text = re.sub(r'\*(.*?)\*', r'\1', text)
        text = re.sub(r'`(.*?)`', r'\1', text)
        p = doc.add_paragraph(text, style='List Number')
        i += 1
        continue

    # Bullet list
    if line.startswith('- ') or line.startswith('* '):
        text = line[2:].strip()
        text = re.sub(r'\*\*(.*?)\*\*', r'\1', text)
        text = re.sub(r'\*(.*?)\*', r'\1', text)
        text = re.sub(r'`(.*?)`', r'\1', text)
        p = doc.add_paragraph(text, style='List Bullet')
        i += 1
        continue

    # Italic line (placeholder markers)
    if line.startswith('*') and line.endswith('*') and not line.startswith('**'):
        text = line.strip('*')
        p = doc.add_paragraph()
        run = p.add_run(text)
        run.italic = True
        run.font.color.rgb = RGBColor(0x88, 0x88, 0x88)
        i += 1
        continue

    # Regular paragraph
    text = line.strip()
    text = re.sub(r'\*\*(.*?)\*\*', r'\1', text)
    text = re.sub(r'\*(.*?)\*', r'\1', text)
    text = re.sub(r'`(.*?)`', r'\1', text)
    if text:
        doc.add_paragraph(text)
    i += 1

flush_table()

doc.save(OUTPUT)
print(f"✅ Word document saved to: {OUTPUT}")
