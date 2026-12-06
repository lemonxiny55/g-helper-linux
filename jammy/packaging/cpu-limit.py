"""Manage one account's Balanced CPU frequency ceiling on Jammy."""

import grp
import json
import os
import pwd
import re
import socket
import struct
import subprocess
import sys
import tempfile
import time
from pathlib import Path


CPUFREQ = Path('/sys/devices/system/cpu/cpufreq')
PROFILE = Path('/sys/firmware/acpi/platform_profile')
SETTINGS = Path('/var/lib/ghelper-jammy-cpu/settings.json')
RUNTIME = Path('/run/ghelper-jammy-cpu')
UNIT = 'ghelper-jammy-cpu.service'


def read_json(path, default=None):
    try:
        return json.loads(path.read_text())
    except FileNotFoundError:
        return default


def save_json(path, content):
    with tempfile.NamedTemporaryFile(mode='w', dir=path.parent, delete=False) as stream:
        new_file = Path(stream.name)
        try:
            json.dump(content, stream)
            stream.write('\n')
            stream.flush()
            os.fsync(stream.fileno())
            new_file.replace(path)
            directory = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY)
            try:
                os.fsync(directory)
            finally:
                os.close(directory)
        finally:
            new_file.unlink(missing_ok=True)


def policies():
    result = {}
    for path in sorted(CPUFREQ.glob('policy*')):
        if not re.fullmatch(r'policy[0-9]+', path.name):
            continue
        if (path / 'scaling_driver').read_text().strip() != 'amd-pstate-epp':
            raise ValueError('The CPU frequency driver must be amd-pstate-epp')
        cpus = (path / 'related_cpus').read_text().split()
        if not cpus or not all(cpu.isascii() and cpu.isdecimal() for cpu in cpus):
            raise ValueError('Invalid CPU policy topology')
        result[path.name] = {
            'cpus': cpus,
            'min': int((path / 'scaling_min_freq').read_text()),
            'max': int((path / 'cpuinfo_max_freq').read_text()),
            'current': int((path / 'scaling_max_freq').read_text()),
        }
    if not result:
        raise ValueError('No CPU frequency policies are available')
    return result


def bounds(nodes):
    return (max((node['min'] + 999) // 1000 for node in nodes.values()),
            min(node['max'] // 1000 for node in nodes.values()))


def frequency_file(name):
    if not re.fullmatch(r'policy[0-9]+', name):
        raise ValueError('Invalid CPU policy')
    return CPUFREQ / name / 'scaling_max_freq'


def write_limit(name, limit):
    fd = os.open(frequency_file(name), os.O_WRONLY | os.O_NOFOLLOW | os.O_TRUNC)
    with os.fdopen(fd, 'w') as stream:
        stream.write(f'{limit}\n')


def verify(expected):
    # amd-pstate can return the previous ceiling briefly while QoS work runs.
    deadline = time.monotonic() + 3
    stable_since = None
    while time.monotonic() < deadline:
        now = time.monotonic()
        if all(int(frequency_file(name).read_text()) == limit for name, limit in expected.items()):
            if stable_since is None:
                stable_since = now
            elif now - stable_since >= .25:
                return
        else:
            stable_since = None
        time.sleep(.05)
    raise OSError('CPU frequency ceilings did not settle at the requested values')


def reconcile(target_mhz):
    journal = RUNTIME / 'ceilings.json'
    previous = read_json(journal, {})
    if not previous and not target_mhz:
        return
    target = target_mhz * 1000 if target_mhz and PROFILE.read_text().strip() == 'balanced' else 0
    if not previous and not target:
        return
    nodes = policies()
    # An offline policy may reappear in the same boot. Keep its record until
    # its topology and ceiling can be checked again.
    committed = {name: old for name, old in previous.items() if name not in nodes}
    staged = dict(committed)
    changes = {}
    for name, node in nodes.items():
        current = node['current']
        old = previous.get(name)
        owned = bool(old and old['cpus'] == node['cpus'] and current in old['managed'])
        original = old['original'] if owned else current
        # If another utility imposes a stricter limit, leave it in effect.
        limit = min(original, target) if target >= node['min'] else original
        if limit != original:
            committed[name] = {'cpus': node['cpus'], 'original': original, 'managed': [limit]}
        if owned or name in committed:
            managed = old['managed'] if owned else []
            if limit != original:
                managed = sorted(set(managed + [limit]))
            staged[name] = {'cpus': node['cpus'], 'original': original, 'managed': managed}
        if current != limit:
            if not node['min'] <= limit <= node['max']:
                raise ValueError('The saved CPU ceiling is outside the current policy bounds')
            changes[name] = limit
    if not changes:
        if committed != previous:
            save_json(journal, committed)
        return

    save_json(journal, staged)
    touched = {}
    try:
        for name, limit in changes.items():
            touched[name] = nodes[name]['current']
            write_limit(name, limit)
        verify(changes)
        if target and PROFILE.read_text().strip() != 'balanced':
            raise OSError('The platform profile changed while applying the CPU ceiling')
        save_json(journal, committed)
    except (OSError, ValueError):
        failures = []
        for name, original in touched.items():
            try:
                write_limit(name, original)
            except OSError as error:
                failures.append(str(error))
        if failures:
            raise OSError('CPU ceiling rollback failed: ' + '; '.join(failures))
        verify(touched)
        save_json(journal, previous)
        raise


def status(settings):
    nodes = policies()
    lo, hi = bounds(nodes)
    return {'configuredMhz': settings['target'], 'minMhz': lo, 'maxMhz': hi,
            'balanced': PROFILE.read_text().strip() == 'balanced',
            'currentMinKhz': min(node['current'] for node in nodes.values()),
            'currentMaxKhz': max(node['current'] for node in nodes.values())}


def set_target(settings, mhz):
    lo, hi = bounds(policies())
    if mhz and not lo <= mhz <= hi:
        raise ValueError(f'Enter a value from {lo} to {hi} MHz')
    reconcile(mhz)
    if settings['target'] != mhz:
        updated = dict(settings, target=mhz)
        try:
            save_json(SETTINGS, updated)
        except OSError:
            reconcile(settings['target'])
            raise
        settings.update(updated)


def request(socket_path, command):
    with socket.socket(socket.AF_UNIX) as client:
        client.settimeout(8)
        client.connect(str(socket_path))
        client.sendall(command.encode('ascii') + b'\n')
        with client.makefile('rb') as stream:
            result = json.loads(stream.readline(4096))
    if 'error' in result:
        raise ValueError(result['error'])
    return result


def serve(settings):
    filename = RUNTIME / 'control.sock'
    os.chown(RUNTIME, 0, settings['gid'])
    os.chmod(RUNTIME, 0o750)
    filename.unlink(missing_ok=True)
    with socket.socket(socket.AF_UNIX) as server:
        server.bind(str(filename))
        os.chown(filename, 0, settings['gid'])
        os.chmod(filename, 0o660)
        server.listen(4)
        server.settimeout(1)
        last_error = None
        next_check = 0
        while True:
            now = time.monotonic()
            if now >= next_check:
                next_check = now + 1
                try:
                    reconcile(settings['target'])
                    last_error = None
                except (OSError, ValueError) as error:
                    if str(error) != last_error:
                        last_error = str(error)
                        print(last_error, file=sys.stderr, flush=True)
            try:
                client, _ = server.accept()
            except TimeoutError:
                continue
            with client:
                credentials = client.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, struct.calcsize('3i'))
                _, uid, _ = struct.unpack('3i', credentials)
                if uid not in (0, settings['uid']):
                    continue
                client.settimeout(.5)
                try:
                    with client.makefile('rb') as stream:
                        line = stream.readline(32)
                    update = re.fullmatch(rb'SET ([0-9]{1,7})\n', line)
                    if update:
                        set_target(settings, int(update[1]))
                    elif line != b'STATUS\n':
                        raise ValueError('Invalid CPU frequency request')
                    result = status(settings)
                except (OSError, ValueError) as error:
                    result = {'error': str(error)}
                try:
                    client.sendall(json.dumps(result).encode('ascii') + b'\n')
                except OSError:
                    pass


def systemctl(*args):
    subprocess.run(['/usr/bin/systemctl', *args, UNIT], check=True)


def enable(account, mhz):
    user = pwd.getpwnam(account)
    group = grp.getgrgid(user.pw_gid)
    if (user.pw_uid <= 0 or user.pw_gid <= 0
            or [u.pw_name for u in pwd.getpwall() if u.pw_gid == user.pw_gid] != [account]
            or set(group.gr_mem) - {account}):
        raise ValueError('Select a local account with a dedicated primary group')
    lo, hi = bounds(policies())
    choices = PROFILE.with_name('platform_profile_choices').read_text().split()
    if 'balanced' not in choices or (mhz is not None and mhz and not lo <= mhz <= hi):
        raise ValueError(f'A Balanced profile and a CPU ceiling in {lo}–{hi} MHz are required')
    settings = read_json(SETTINGS)
    new_grant = settings is None
    if new_grant:
        SETTINGS.parent.mkdir(mode=0o700, exist_ok=True)
        save_json(SETTINGS, {'uid': user.pw_uid, 'gid': user.pw_gid, 'target': mhz or 0})
    elif (settings['uid'], settings['gid']) != (user.pw_uid, user.pw_gid):
        raise ValueError('Disable the existing CPU grant before changing account')
    try:
        systemctl('enable', '--now')
        for _ in range(50):
            try:
                command = 'STATUS' if mhz is None else f'SET {mhz}'
                print(json.dumps(request(RUNTIME / 'control.sock', command)))
                return
            except (ConnectionError, FileNotFoundError):
                time.sleep(.1)
        raise OSError('The CPU frequency service did not start')
    except (OSError, ValueError, subprocess.CalledProcessError):
        if new_grant:
            disable()
        raise


def disable():
    if SETTINGS.is_file():
        systemctl('stop')
        try:
            reconcile(0)
            systemctl('disable')
        except (OSError, ValueError, subprocess.CalledProcessError):
            systemctl('start')
            raise
        SETTINGS.unlink()
        (RUNTIME / 'ceilings.json').unlink(missing_ok=True)
        (RUNTIME / 'control.sock').unlink(missing_ok=True)
        if RUNTIME.exists():
            RUNTIME.rmdir()
        if SETTINGS.parent.exists():
            SETTINGS.parent.rmdir()


def main(args):
    if os.geteuid() != 0:
        raise PermissionError('Administrator privileges required')
    if args == ['serve']:
        settings = read_json(SETTINGS)
        if settings is not None:
            serve(settings)
    elif args[:1] == ['enable-cpu'] and len(args) in (2, 3):
        if len(args) == 3 and not re.fullmatch(r'[0-9]{1,7}', args[2]):
            raise ValueError('Enter the CPU ceiling in whole MHz')
        enable(args[1], int(args[2]) if len(args) == 3 else None)
    elif args == ['disable-cpu']:
        disable()
    else:
        raise ValueError('Usage: ghelper-jammy-access enable-cpu ACCOUNT [MHz] | disable-cpu')


if __name__ == '__main__':
    try:
        main(sys.argv[1:])
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
