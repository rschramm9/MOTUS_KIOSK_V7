#!/usr/bin/env python3
"""Root-only persistent installer state. No shell evaluation or secret values."""
import datetime
import json
import os
from pathlib import Path
import re
import stat
import sys
import tempfile

BASE = Path('/var/lib/motus-install')
PHASES = ('ACCOUNT', 'UPDATE', 'UPDATE-REBOOT', 'PREPARE', 'SHINY-CHECK',
          'ACTIVATE', 'DESKTOP', 'FINAL-REBOOT', 'PROFILE-PATCH', 'FULLSCREEN-REBOOT', 'ACCEPTANCE', 'DONE')
MANUAL = {'UPDATE-REBOOT', 'SHINY-CHECK', 'FINAL-REBOOT', 'PROFILE-PATCH', 'FULLSCREEN-REBOOT', 'ACCEPTANCE'}
STATUSES = {'READY', 'RUNNING', 'WAITING', 'FAILED', 'CANCELLED', 'COMPLETE'}
HEX = re.compile(r'[0-9a-f]{40}')
BOOT = re.compile(r'[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}')
USER = re.compile(r'[A-Za-z_][A-Za-z0-9_-]{0,31}')
MACHINE = re.compile(r'[0-9a-f]{32}')


def require(condition, message):
    if not condition:
        raise ValueError(message)


def safe(path, directory=False, private=False, owner=0):
    s = path.lstat()
    require(s.st_uid == owner and (stat.S_ISDIR(s.st_mode) if directory else stat.S_ISREG(s.st_mode)),
            f'Unsafe owner/type: {path}')
    require(not s.st_mode & (0o077 if private else 0o022), f'Unsafe permissions: {path}')
    if not directory:
        require(s.st_nlink == 1, f'Unexpected hard link: {path}')


def exists(p):
    return p.exists() or p.is_symlink()


def atomic(path, data):
    fd, tmp = tempfile.mkstemp(prefix='.motus-', dir=path.parent)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8') as f:
            json.dump(data, f, sort_keys=True)
            f.write('\n')
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, path)
        dfd = os.open(path.parent, os.O_DIRECTORY)
        try:
            os.fsync(dfd)
        finally:
            os.close(dfd)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


def load(path):
    safe(path, private=True)
    with path.open(encoding='utf-8') as f:
        return json.load(f)


def timestamp():
    return datetime.datetime.now(datetime.timezone.utc).isoformat()


def new_state(revision, machine):
    require(HEX.fullmatch(revision) and MACHINE.fullmatch(machine), 'Invalid revision or machine identity')
    return dict(schema=1, revision=revision, machine=machine, phase='ACCOUNT', status='READY',
                user='', uid=0, boot='', updated=timestamp(), result=0, history=[])


def validate(s, revision, machine):
    require(isinstance(s, dict) and set(s) == set(new_state(revision, machine)), 'Invalid progress schema')
    require(s['schema'] == 1 and s['revision'] == revision and s['machine'] == machine,
            'State version, approved Git revision or machine differs; stop for review')
    require(s['phase'] in PHASES and s['status'] in STATUSES, 'Invalid phase/status')
    require((s['phase'] == 'DONE') == (s['status'] == 'COMPLETE'), 'Invalid completion state')
    require((s['phase'] in MANUAL and s['status'] == 'WAITING') or
            (s['phase'] not in MANUAL and s['status'] != 'WAITING'), 'Invalid manual gate state')
    require(type(s['uid']) is int and
            ((s['phase'] == 'ACCOUNT' and s['user'] == '' and s['uid'] == 0) or
             (USER.fullmatch(s['user']) and s['user'] not in ('admin','root') and 1000 <= s['uid'] < 65534)),
            'Invalid account binding')
    require(s['boot'] == '' or BOOT.fullmatch(s['boot']), 'Invalid boot identity')
    require(type(s['result']) is int and 0 <= s['result'] <= 255 and
            isinstance(s['updated'], str) and isinstance(s['history'], list), 'Invalid result/history')
    require(len(s['history']) == PHASES.index(s['phase']), 'Invalid completed phase history')
    for phase, record in zip(PHASES, s['history']):
        require(isinstance(record, dict) and set(record) == {'phase','at'} and
                record['phase'] == phase and isinstance(record['at'], str), 'Invalid phase history')


def transition(s, action, boot, *args):
    phase, status = s['phase'], s['status']
    require(BOOT.fullmatch(boot), 'Invalid current boot ID')
    if action == 'begin':
        require(not args and status in ('READY','CANCELLED') and phase not in MANUAL and phase != 'DONE',
                'Cannot start this phase; inspect progress')
        s.update(status='RUNNING', result=0)
    elif action == 'result':
        require(status == 'RUNNING' and len(args) == 1, 'No running phase')
        rc = int(args[0])
        require(1 <= rc <= 255, 'Invalid nonzero exit code')
        s.update(status='CANCELLED' if rc == 10 else 'FAILED', result=rc)
    elif action == 'advance':
        require(status in ('RUNNING','WAITING') and phase != 'DONE', 'Phase has not started')
        if phase == 'ACCOUNT':
            require(len(args) == 2 and USER.fullmatch(args[0]) and args[0] not in ('admin','root') and
                    1000 <= int(args[1]) < 65534, 'Invalid account binding')
            s.update(user=args[0], uid=int(args[1]))
        else:
            require(not args, 'Unexpected arguments')
        if phase in ('UPDATE-REBOOT','FINAL-REBOOT','FULLSCREEN-REBOOT'):
            require(s['boot'] and s['boot'] != boot, 'A deliberate reboot is still required')
        if phase in ('UPDATE','ACTIVATE','DESKTOP','PROFILE-PATCH'):
            s['boot'] = boot
        s['history'].append({'phase': phase, 'at': timestamp()})
        next_phase = PHASES[PHASES.index(phase)+1]
        s.update(phase=next_phase, status='COMPLETE' if next_phase == 'DONE' else
                 'WAITING' if next_phase in MANUAL else 'READY', result=0)
    else:
        raise ValueError('Unknown transition')
    s['updated'] = timestamp()
    return s


def main():
    require(os.geteuid() == 0, 'State helper must run through sudo from trusted admin checkout')
    require(len(sys.argv) >= 3, 'Usage: Rpi5-InstallState.py ACTION REVISION [args]')
    action, revision, *args = sys.argv[1:]
    machine = Path('/etc/machine-id').read_text().strip()
    boot = Path('/proc/sys/kernel/random/boot_id').read_text().strip()
    require(HEX.fullmatch(revision) and MACHINE.fullmatch(machine), 'Invalid revision/machine')
    p = BASE / 'install-progress.json'
    credential = BASE / 'credentials.json'
    lock = BASE / 'installer.lock'
    safe(BASE.parent, directory=True)
    if action == 'lock-init':
        require(not args, 'Unexpected arguments')
        if not exists(BASE):
            BASE.mkdir(mode=0o755)
        safe(BASE, directory=True)
        try:
            fd = os.open(lock, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o644)
            os.fchmod(fd, 0o644)
            os.close(fd)
        except FileExistsError:
            pass
        safe(lock)
        return
    if action in ('get', 'credential-check') and not exists(BASE):
        raise ValueError('No installer state directory')
    if action == 'credential-create' and not exists(BASE):
        BASE.mkdir(mode=0o755)
    safe(BASE, directory=True)
    if action.startswith('credential-'):
        require(len(args) == 2 and USER.fullmatch(args[0]) and args[0] not in ('admin','root') and
                1000 <= int(args[1]) < 65534, 'Invalid credential account binding')
        expected = dict(schema=1, revision=revision, machine=machine, user=args[0], uid=int(args[1]))
        if action == 'credential-create':
            require(not exists(credential), 'Credential marker exists; manual review required')
            atomic(credential, expected)
        elif action == 'credential-check':
            require(load(credential) == expected, 'Credential setup not confirmed for approved account/revision')
        else:
            raise ValueError('Unknown credential action')
        return
    if action == 'init':
        require(not args and not exists(p), 'Progress exists; do not initialize again')
        atomic(p, new_state(revision, machine))
        return
    s = load(p)
    validate(s, revision, machine)
    if action == 'get':
        require(not args, 'Unexpected arguments')
        print(s['phase'], s['status'], s['user'] or '-', s['uid'], s['boot'] or '-', s['result'])
        return
    transition(s, action, boot, *args)
    validate(s, revision, machine)
    atomic(p, s)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, TypeError, KeyError) as e:
        print(f'ERROR: {e}', file=sys.stderr)
        sys.exit(1)
