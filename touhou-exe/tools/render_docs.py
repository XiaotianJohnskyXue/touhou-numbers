from pathlib import Path
import html,re

def inline(value):
    escaped = html.escape(value)
    escaped = re.sub(r'\[([^\]]+)\]\(([^)]+)\)', r'<a href="\2">\1</a>', escaped)
    escaped = re.sub(r'\*\*([^*]+)\*\*', r'<strong>\1</strong>', escaped)
    return re.sub(r'`([^`]+)`', r'<code>\1</code>', escaped)

def document(title, markdown):
    """Small local Markdown subset: headings, paragraphs, lists and GFM tables."""
    lines = markdown.splitlines()
    body = []
    table = False
    listing = False
    for index, line in enumerate(lines):
        line = line.strip()
        if table and not line.startswith('|'):
            body.append('</tbody></table></div>'); table = False
        if listing and not line.startswith('- '):
            body.append('</ul>'); listing = False
        if not line:
            continue
        if line.startswith('|'):
            if re.fullmatch(r'[| :\-]+', line):
                continue
            cells = line.strip('|').split('|')
            if not table:
                body.append('<div class="scroll"><table><thead><tr>' + ''.join('<th>'+inline(c)+'</th>' for c in cells) + '</tr></thead><tbody>')
                table = True
            else:
                body.append('<tr>' + ''.join('<td>'+inline(c)+'</td>' for c in cells) + '</tr>')
        elif line.startswith('#'):
            level = min(6, len(line) - len(line.lstrip('#')))
            body.append(f'<h{level}>' + inline(line[level:].strip()) + f'</h{level}>')
        elif line.startswith('- '):
            if not listing:
                body.append('<ul>'); listing = True
            body.append('<li>'+inline(line[2:])+'</li>')
        else:
            body.append('<p>'+inline(line)+'</p>')
    if table: body.append('</tbody></table></div>')
    if listing: body.append('</ul>')
    return '<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>'+html.escape(title)+'''</title>
<style>body{margin:0;background:#15222c;color:#e8ece4;font:17px/1.8 "Microsoft YaHei",sans-serif}main{max-width:1180px;margin:auto;padding:36px}h1,h2,h3{color:#e7cb91;line-height:1.5}h2{margin-top:2em;border-bottom:1px solid #50616a}a{color:#a5dce6}p{max-width:1050px}.scroll{overflow-x:auto}table{border-collapse:collapse;min-width:780px;width:100%;font-size:15px}td,th{border:1px solid #50616a;padding:10px;vertical-align:top}th{background:#253b46;text-align:left}code{color:#bfe0d4}li{margin-bottom:.5em}small{color:#a5b6bf} @media(max-width:700px){main{padding:16px}}</style><main>''' + '\n'.join(body) + '</main></html>'


if __name__ == "__main__":
    for p in (Path(__file__).resolve().parents[1]/"docs").glob("*.md"):
        p.with_suffix(".html").write_text(document(p.stem,p.read_text(encoding="utf-8")),encoding="utf-8")
