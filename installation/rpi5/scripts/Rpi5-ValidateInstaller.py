#!/usr/bin/env python3
"""Isolated tests of v025 state transitions, phase result contract and password prompts."""
import copy
import os
from pathlib import Path
import runpy
import subprocess
import tempfile

root = Path(__file__).resolve().parent
mod = runpy.run_path(str(root/'Rpi5-InstallState.py'))
new, validate, step = (mod[k] for k in ('new_state','validate','transition'))
rev, machine = 'a'*40, 'b'*32
boot1, boot2, boot3 = ('1'*8+'-1111-1111-1111-'+'1'*12, '2'*8+'-2222-2222-2222-'+'2'*12, '3'*8+'-3333-3333-3333-'+'3'*12)
def reject(func, *args):
    try: func(*args)
    except (ValueError, TypeError, OSError): return
    raise AssertionError('Unexpected acceptance')

s = new(rev,machine)
validate(s,rev,machine)
reject(validate,s,'c'*40,machine)
reject(validate,s,rev,'c'*32)
reject(step,copy.deepcopy(s),'advance',boot1,'FIELD_KIOSK','1001')
step(s,'begin',boot1)
reject(step,copy.deepcopy(s),'begin',boot1)
step(s,'result',boot1,'10')
assert s['status']=='CANCELLED'
step(s,'begin',boot1)
step(s,'advance',boot1,'FIELD_KIOSK','1001')
validate(s,rev,machine)
assert s['phase']=='UPDATE'
step(s,'begin',boot1)
step(s,'advance',boot1)
assert s['phase']=='UPDATE-REBOOT'
reject(step,copy.deepcopy(s),'advance',boot1)
step(s,'advance',boot2)
assert s['phase']=='PREPARE'
step(s,'begin',boot2)
failed=copy.deepcopy(s)
step(failed,'result',boot2,'1')
assert failed['status']=='FAILED'
reject(step,failed,'begin',boot2)
step(s,'advance',boot2)
assert s['phase']=='SHINY-CHECK'
reject(step,copy.deepcopy(s),'begin',boot2)
step(s,'advance',boot2)
for phase in ('ACTIVATE','DESKTOP'):
    assert s['phase']==phase
    step(s,'begin',boot2); step(s,'advance',boot2)
assert s['phase']=='FINAL-REBOOT'
reject(step,copy.deepcopy(s),'advance',boot2)
step(s,'advance',boot3)
assert s['phase']=='PROFILE-PATCH'
step(s,'advance',boot3)
assert s['phase']=='FULLSCREEN-REBOOT'
reject(step,copy.deepcopy(s),'advance',boot3)
boot4='44444444-4444-4444-4444-444444444444'
step(s,'advance',boot4)
assert s['phase']=='ACCEPTANCE'
step(s,'advance',boot4)
assert s['phase']=='DONE' and s['status']=='COMPLETE'
validate(s,rev,machine)
reject(step,copy.deepcopy(s),'begin',boot3)
bad=copy.deepcopy(s); bad['password']='should never appear'
reject(validate,bad,rev,machine)
bad=copy.deepcopy(s); bad['history'].pop()
reject(validate,bad,rev,machine)
print('PASS: complete phase sequence, explicit reboot gates, cancel/retry, fail closed, identity, revision, schema and history')

with tempfile.TemporaryDirectory() as t:
    p=Path(t)/'state.json'
    mod['atomic'](p,s)
    assert p.stat().st_mode & 0o777 == 0o600
    mod['safe'](p,private=True,owner=os.getuid())
    link=Path(t)/'link'; link.symlink_to(p)
    reject(mod['safe'],link,False,True,os.getuid())
    p.chmod(0o666); reject(mod['safe'],p,False,True,os.getuid())
print('PASS: atomic progress persistence; private mode, symlink and unsafe permission rejection')

helper=root/'Rpi5-InstallCommon.sh'
# No actual credentials/account created; verify function result without printing input.
for input_text,rc,needle in [
    ('\n\nfirst\nsecond\n  demo  \n  demo  \n',0,'Passwords do not match'),
    ('demo\n',1,'Choose the Linux kiosk account password'),
]:
    cmd='source "$1"; unset password; motus_prompt_password || exit 1; [[ $password == "  demo  " ]]'
    p=subprocess.run(['bash','-c',cmd,'_',str(helper)],input=input_text,text=True,capture_output=True)
    assert p.returncode==rc and needle in p.stdout+p.stderr,p
    assert '  demo  ' not in p.stdout+p.stderr and 'first' not in p.stdout+p.stderr
print('PASS: password empty/mismatch retry, literal whitespace, EOF, no echoed test secret')

# Extract actual orchestration function and mock the state helper/check exclusively.
wrapper=(root/'Rpi5-Install.sh').read_text()
body=wrapper.split('run_phase(){',1)[1].split('\nif [[ $mode == --status ]]',1)[0]
for child,post,expected,events in [
    (0,0,0,['begin','advance']),
    (0,1,1,['begin','result 1']),
    (10,0,10,['begin','result 10']),
    (7,0,7,['begin','result 7']),
]:
    prefix='''set -Eeuo pipefail
phase=PREPARE
state(){ printf 'EVENT:%s\\n' "$*"; }
guide(){ :; }
resume_hint(){ :; }
die(){ echo "$*"; exit 1; }
check(){ return "$POST"; }
child(){ return "$CHILD"; }
'''
    env={**os.environ,'POST':str(post),'CHILD':str(child)}
    p=subprocess.run(['bash','-c',prefix+'run_phase(){'+body+'\nrun_phase check child\n'],capture_output=True,text=True,env=env)
    assert p.returncode==expected,(p.stdout,p.stderr)
    assert [line[6:] for line in p.stdout.splitlines() if line.startswith('EVENT:')]==events,p
print('PASS: actual wrapper phase result/cancellation handling, postcondition failure prevents completion')
for phase in mod['PHASES']:
    assert phase in wrapper
for name in ('Rpi5-Install.sh','Rpi5-InstallState.py'):
    assert name in (root/'Rpi5-Bootstrap.sh').read_text()
print('PASS: wrapper/bootstrap integration and phase reference coverage (guide v039 numbering)')

# Exercise the installed entry point without creating /usr/local files or doing privileged work.
with tempfile.TemporaryDirectory() as directory:
    home = Path(directory)
    installed = home/'installer'/'scripts'
    installed.mkdir(parents=True)
    launcher = installed/'Rpi5-Install.sh'
    test_wrapper = wrapper.replace('/usr/local/lib/motus-kiosk/installer/scripts', str(installed))
    platform_start = test_wrapper.index('[[ $(uname -m)')
    platform_end = test_wrapper.index('(( $# <= 1 ))', platform_start)
    launcher.write_text(test_wrapper[:platform_start] + test_wrapper[platform_end:])
    (installed/'Rpi5-InstallCommon.sh').write_text(
        'motus_load_config(){ KIOSK_USER=FIELD_KIOSK; }\n'
        'motus_installer_revision(){ printf "%s\\n" "$REVISION"; }\n'
    )
    commands = home/'bin'
    commands.mkdir()
    for name, code in {
        'id': 'case "$1" in -u) echo 1000;; -un) echo "$CALLER";; esac',
        'readlink': 'echo "$RESOLVED"',
        'sudo': ('case "$1" in -v) exit 0;; python3) '
                 'echo "UPDATE PENDING FIELD_KIOSK 1001 - -";; *) exit 99;; esac'),
        'git': 'exit 99',
    }.items():
        command = commands/name
        command.write_text('#!/bin/bash\n' + code + '\n')
        command.chmod(0o755)
    for caller, code in [('admin', 0), ('FIELD_KIOSK', 0), ('other', 1)]:
        env = {**os.environ, 'PATH': f"{commands}:{os.environ['PATH']}",
               'CALLER': caller, 'RESOLVED': str(launcher), 'REVISION': rev}
        result = subprocess.run(['bash', str(launcher), '--status'], env=env,
                                capture_output=True, text=True)
        assert result.returncode == code, (caller, result.stdout, result.stderr)
        if code == 0:
            assert 'Recorded phase: UPDATE' in result.stdout
            assert 'motus-install --resume' in result.stdout
print('PASS: installed status uses the approved revision for either account without a second Git checkout')

# Verify the exact existing profile writer and new read-only verification against a fixture.
profile_script=(root/'Rpi5-PatchOpenKioskStatusPanel.sh').read_text()
profile_py=profile_script.split("<<'PY'\n",1)[1].rsplit('\nPY',1)[0]
with tempfile.TemporaryDirectory() as t:
    home=Path(t)
    base=home/'.mdg/openkiosk'
    p=base/'fixture.default'
    p.mkdir(parents=True)
    (base/'profiles.ini').write_text('[Profile0]\nPath=fixture.default\nIsRelative=1\n')
    # Replace only home lookup to isolate the unprivileged actual Python implementation.
    code=profile_py.replace('Path(pwd.getpwuid(os.getuid()).pw_dir).resolve()', 'Path(sys.argv[2]).resolve()')
    def fixture(mode):
        return subprocess.run(['python3','-c',code,mode,t],text=True,capture_output=True)
    assert fixture('--verify').returncode!=0
    assert not (p/'user.js').exists()
    assert fixture('patch').returncode==0
    before={f.relative_to(p):f.read_bytes() for f in p.rglob('*') if f.is_file()}
    assert fixture('--verify').returncode==0
    assert before=={f.relative_to(p):f.read_bytes() for f in p.rglob('*') if f.is_file()}
    (p/'user.js').write_text('// altered\n')
    assert fixture('--verify').returncode!=0
    assert (p/'user.js').read_text()=='// altered\n'
print('PASS: actual profile patch/read-only verify, missing/altered content, no mutation in verify mode')
