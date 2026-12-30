"""Isolated tests of exact watchdog logic and installer selection; no live network changes."""
import os, pathlib, subprocess, tempfile
root=pathlib.Path(__file__).resolve().parent
uuid='11111111-2222-3333-4444-555555555555'
with tempfile.TemporaryDirectory() as d:
    t=pathlib.Path(d); b=t/'bin'; b.mkdir()
    def mock(name, content):
        p=b/name; p.write_text('#!/bin/bash\n'+content); p.chmod(0o755)
    mock('systemctl','echo "$*" >> "$CALLS"; exit "${SYSTEM_RC:-0}"')
    mock('nmcli', r'''case "$*" in
radio\ wifi) echo "${RADIO:-enabled}";;
*-g\ GENERAL.TYPE*) echo "${TYPE:-wifi}";;
*-g\ GENERAL.NM-MANAGED*) echo "${MANAGED:-yes}";;
*-g\ GENERAL.AUTOCONNECT*) echo "${DEVICE_AUTO:-yes}";;
*-g\ GENERAL.STATE*) echo "${STATE:-30 (disconnected)}";;
*-g\ GENERAL.CON-UUID*) echo "${ACTIVE_UUID:---}";;
*-g\ connection.autoconnect*) echo "${PROFILE_AUTO:-yes}";;
*-g\ connection.type*) echo "${PROFILE_TYPE:-802-11-wireless}";;
*-g\ connection.interface-name*) echo "${BINDING:---}";;
--wait*) echo "$*" >> "$CALLS"; exit "${CONNECT_RC:-0}";;
*) echo "Unexpected nmcli: $*" >&2; exit 1;;
esac''')
    script=t/'watchdog'; script.write_text((root/'MotusWifiRecovery.sh').read_text().replace('export PATH=/usr/sbin:/usr/bin:/sbin:/bin',f'export PATH={b}:/usr/sbin:/usr/bin:/sbin:/bin'))
    calls=t/'calls'
    def run(extra, needle, connects=False, success=True):
        calls.write_text('')
        env={**os.environ,'WIFI_DEVICE':'wlan0','WIFI_PROFILE_UUID':uuid,'WIFI_CONNECT_TIMEOUT':'30','CALLS':str(calls),**extra}
        p=subprocess.run(['bash',str(script),'--verbose'],env=env,text=True,capture_output=True)
        assert (p.returncode==0)==success and needle in p.stdout,(p.stdout,p.stderr)
        assert ('--wait 30 connection up uuid '+uuid+' ifname wlan0' in calls.read_text())==connects
    run({},'recovery successful',True)
    run({'CONNECT_RC':'1'},'will retry',True)
    run({},'recovery successful',True)
    for env,needle in [
        ({'STATE':'100 (connected)'},'No recovery required'),
        ({'STATE':'50 (configuring)'},'No recovery required'),
        ({'RADIO':'disabled'},'radio disabled'),
        ({'DEVICE_AUTO':'no'},'Device autoconnect disabled'),
        ({'PROFILE_AUTO':'no'},'Profile autoconnect disabled'),
        ({'MANAGED':'no'},'unmanaged'),
        ({'TYPE':'ethernet'},'not a Wi-Fi device'),
        ({'SYSTEM_RC':'1'},'NetworkManager is not active')]:
        run(env,needle)
    run({'WIFI_CONNECT_TIMEOUT':'0'},'Invalid connection timeout',success=False)
    run({'WIFI_PROFILE_UUID':''},'Missing Wi-Fi recovery configuration',success=False)
    print('PASS: exact Wi-Fi watchdog recovery, retry, healthy/transitional state, administrative controls and invalid configuration')
    # Use isolated destinations; substitute privileged ownership with current UID/GID only.
    scripts = t/'scripts'
    resources = t/'resources'
    scripts.mkdir()
    resources.mkdir()
    (scripts/'MotusWifiRecovery.sh').write_bytes((root/'MotusWifiRecovery.sh').read_bytes())
    for name in ('motus-wifi-recovery.service', 'motus-wifi-recovery.timer', '99-motus-wifi-powersave.conf'):
        (resources/name).write_bytes((root.parent/'resources'/name).read_bytes())
    for name in ('etc/systemd/system','etc/NetworkManager/conf.d','usr/local/lib/motus-kiosk'):
        (t/name).mkdir(parents=True)
    mock('systemd-analyze','exit 0')
    helper=(root/'Rpi5-ConfigureWifiRecovery.sh').read_text().replace('export PATH=/usr/sbin:/usr/bin:/sbin:/bin',f'export PATH={b}:/usr/sbin:/usr/bin:/sbin:/bin').replace('$EUID == 0',f'$EUID == {os.getuid()}').replace('== 0:644',f'== {os.getuid()}:644').replace('-o root -g root',f'-o {os.getuid()} -g {os.getgid()}').replace('chown root:root',f'chown {os.getuid()}:{os.getgid()}')
    for path in ('/etc/motus-kiosk','/etc/NetworkManager/conf.d','/etc/systemd/system','/usr/local/lib/motus-kiosk'):
        helper=helper.replace(path,str(t)+path)
    setup=scripts/'setup'; setup.write_text(helper)
    conf=t/'etc/motus-kiosk/wifi-recovery.conf'
    def install(extra,args,needle,success=True):
        calls.write_text('')
        p=subprocess.run(['bash',str(setup),*args],env={**os.environ,'CALLS':str(calls),**extra},capture_output=True,text=True)
        assert (p.returncode==0)==success and needle in p.stdout+p.stderr,(p.stdout,p.stderr)
    install({},[],'not enabled')
    assert not conf.exists() and 'enable --now' not in calls.read_text()
    install({'ACTIVE_UUID':uuid},[],'PASS: Wi-Fi recovery configured')
    assert f'WIFI_PROFILE_UUID={uuid}' in conf.read_text() and 'enable --now' in calls.read_text()
    install({},[],'PASS: Wi-Fi recovery configured')
    install({},['--profile','invalid'],'Invalid profile UUID',False)
    install({'PROFILE_TYPE':'802-3-ethernet'},['--profile',uuid],'not Wi-Fi',False)
    install({'PROFILE_AUTO':'no'},['--profile',uuid],'autoconnect is disabled',False)
    install({'BINDING':'wlan1'},['--profile',uuid],'another interface',False)
    install({},['--profile',uuid],'PASS: Wi-Fi recovery configured')
    print('PASS: isolated Wi-Fi installer Ethernet-only, active profile, retained profile, explicit UUID and invalid/ineligible profile rejection')
