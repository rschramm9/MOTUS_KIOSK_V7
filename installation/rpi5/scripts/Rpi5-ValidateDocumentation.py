#!/usr/bin/env python3
"""Verify v039 guide, quick-start, wrapper references and Word anchors in full review tree."""
from pathlib import Path
import re
import subprocess
import zipfile
from xml.etree import ElementTree as ET

scripts = Path(__file__).resolve().parent
docs = scripts.parent/'documentation'
master = docs/'MOTUS_KIOSK_RPi5_Installation_Guide_v039.md'
word = master.with_suffix('.docx')
quick = docs/'2_INSTALLATION_QUICKSTART_RPI.md'
osguide = docs/'1_RPI_START_HERE.md'
maintenance = docs/'5_MAINTENANCE_RPI.md'
wrapper = (scripts/'Rpi5-Install.sh').read_text()
anchors = dict(re.findall(r'<a id="([a-z0-9-]+)"></a>\n#+ (.+)', master.read_text()))
phases = ('ACCOUNT','UPDATE','UPDATE-REBOOT','PREPARE','SHINY-CHECK','ACTIVATE','DESKTOP',
          'FINAL-REBOOT','PROFILE-PATCH','FULLSCREEN-REBOOT','ACCEPTANCE','DONE')
guide = 'guide(){'+wrapper.split('guide(){',1)[1].split('heading(){',1)[0]
for phase in phases:
    output = subprocess.check_output(['bash','-c','die(){ exit 1; }; '+guide+'\nguide "$1"','_',phase],text=True)
    assert 'Master Installation Guide v039' in output and master.name in output
    references = re.findall(r'([^;\n]+?) \(#([a-z0-9-]+)\)',output)
    assert references
    for title,anchor in references:
        assert anchor in anchors, (phase,anchor)
        assert title.strip().endswith(anchors[anchor]),(phase,title,anchors[anchor])
    if phase != 'DONE':
        assert '#phase-'+phase.lower() in quick.read_text(),phase
assert '#phase-bootstrap' in quick.read_text()
print('PASS: actual wrapper phase outputs match v039 headings/anchors; quick-start covers every phase')

# Validate all local links on new/restructured guides. Ignore external URLs (not their content).
for doc in (master,quick,osguide,maintenance,docs/'README.md'):
    for href in re.findall(r'(?<!!)\[[^\]]*\]\(([^)]+)\)',doc.read_text()):
        if re.match(r'^[a-z]+:',href): continue
        path,_,anchor=href.partition('#')
        dest=(doc.parent/path).resolve() if path else doc
        assert dest.is_file(),(doc.name,href)
        if anchor:
            assert 'id="'+anchor+'"' in dest.read_text(),(doc.name,href)
print('PASS: relative links and explicit anchors in new/restructured guides and source README')

# Syntax only: do not execute production commands from documentation.
count=0
for doc in (master,quick,osguide,maintenance):
    for body in re.findall(r'(?:\x60{3}|~{3})bash\n(.*?)(?:\x60{3}|~{3})',doc.read_text(),re.S):
        result=subprocess.run(['bash','-n'],input=body,text=True,capture_output=True)
        assert result.returncode==0,(doc.name,result.stderr,body)
        count+=1
print(f'PASS: {count} bash command examples parse without executing')

ns={'w':'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
w='{'+ns['w']+'}'
with zipfile.ZipFile(word) as z:
    assert z.testzip() is None
    doc=ET.fromstring(z.read('word/document.xml'))
    bookmarks={e.attrib[w+'name'] for e in doc.findall('.//w:bookmarkStart',ns)}
    assert set(anchors)<=bookmarks,(set(anchors)-bookmarks)
    internal={e.attrib[w+'anchor'] for e in doc.findall('.//w:hyperlink',ns) if w+'anchor' in e.attrib}
    assert internal<=bookmarks,(internal-bookmarks)
    assert {'phase-'+phase.lower() for phase in phases if phase!='DONE'}<=internal
    # Markdown headings also exist as native Word paragraphs, not just bookmarks.
    paras=[''.join(e.text or '' for e in p.findall('.//w:t',ns)) for p in doc.findall('.//w:p',ns)]
    norm=lambda v:v.replace("’","'").replace("‘","'")
    for heading in anchors.values(): assert norm(heading) in [norm(v) for v in paras],heading
print('PASS: Word container, native section headings, all explicit bookmarks and internal hyperlinks')
