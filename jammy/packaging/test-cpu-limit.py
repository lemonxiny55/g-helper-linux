import runpy
import tempfile
import threading
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch


cpu = runpy.run_path(str(Path(__file__).with_name('cpu-limit.py')))['reconcile'].__globals__


class CpuLimitTest(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        root = Path(scratch.name)
        self.policies = root / 'cpufreq'
        self.profile = root / 'profile'
        runtime = root / 'run'
        runtime.mkdir()
        state = root / 'state'
        state.mkdir()
        cpu.update(CPUFREQ=self.policies, PROFILE=self.profile, RUNTIME=runtime, SETTINGS=state / 'settings.json')
        self.profile.write_text('balanced\n')
        self.profile.with_name('platform_profile_choices').write_text('quiet balanced performance\n')
        for index, maximum in enumerate((5313000, 4900000)):
            policy = self.policies / f'policy{index}'
            policy.mkdir(parents=True)
            for name, value in {'scaling_driver': 'amd-pstate-epp', 'related_cpus': index,
                                'scaling_min_freq': 400000, 'scaling_max_freq': maximum,
                                'cpuinfo_max_freq': 5313000}.items():
                (policy / name).write_text(f'{value}\n')

    def ceilings(self):
        return [int((self.policies / f'policy{i}' / 'scaling_max_freq').read_text()) for i in range(2)]

    def test_boot_switch_update_and_reset(self):
        settings = {'target': 4000}
        cpu['save_json'](cpu['SETTINGS'], settings)
        cpu['reconcile'](cpu['read_json'](cpu['SETTINGS'])['target'])
        self.assertEqual(self.ceilings(), [4000000, 4000000])
        self.profile.write_text('performance\n')
        cpu['reconcile'](settings['target'])
        self.assertEqual(self.ceilings(), [5313000, 4900000])
        cpu['set_target'](settings, 3800)
        self.assertEqual(self.ceilings(), [5313000, 4900000])
        self.profile.write_text('balanced\n')
        cpu['reconcile'](cpu['read_json'](cpu['SETTINGS'])['target'])
        self.assertEqual(self.ceilings(), [3800000, 3800000])
        cpu['set_target'](settings, 0)
        self.assertEqual(self.ceilings(), [5313000, 4900000])
        self.assertEqual(cpu['read_json'](cpu['SETTINGS'])['target'], 0)

    def test_delayed_reads_then_restore(self):
        write = cpu['write_limit']
        timers = []

        def delayed(name, limit):
            timer = threading.Timer(.12, write, args=(name, limit))
            timers.append(timer)
            timer.start()

        try:
            with patch.dict(cpu, write_limit=delayed):
                cpu['reconcile'](4000)
                self.assertEqual(self.ceilings(), [4000000, 4000000])
                cpu['reconcile'](0)
                self.assertEqual(self.ceilings(), [5313000, 4900000])
        finally:
            for timer in timers:
                timer.join()

    def test_partial_write_failure_rolls_back(self):
        write = cpu['write_limit']

        def fail_second(name, limit):
            if name == 'policy1' and limit == 4000000:
                raise OSError('simulated failed write')
            write(name, limit)

        with patch.dict(cpu, write_limit=fail_second), self.assertRaisesRegex(OSError, 'simulated failed write'):
            cpu['reconcile'](4000)
        self.assertEqual(self.ceilings(), [5313000, 4900000])
        self.assertEqual(cpu['read_json'](cpu['RUNTIME'] / 'ceilings.json'), {})

    def test_does_not_override_lower_external_limit(self):
        cpu['reconcile'](4000)
        cpu['write_limit']('policy1', 3700000)
        cpu['reconcile'](4000)
        self.assertEqual(self.ceilings(), [4000000, 3700000])
        cpu['reconcile'](0)
        self.assertEqual(self.ceilings(), [5313000, 3700000])

    def test_default_grant_and_disable_restore(self):
        account = SimpleNamespace(pw_name='tester', pw_uid=1701, pw_gid=1707)
        pwd = SimpleNamespace(getpwnam=lambda _: account, getpwall=lambda: [account])
        grp = SimpleNamespace(getgrgid=lambda _: SimpleNamespace(gr_mem=[]))
        calls = []
        with patch.dict(cpu, pwd=pwd, grp=grp, systemctl=lambda *args: calls.append(args),
                        request=lambda *_: {'configuredMhz': 0}):
            cpu['enable']('tester', None)
            settings = cpu['read_json'](cpu['SETTINGS'])
            self.assertEqual(settings, {'uid': 1701, 'gid': 1707, 'target': 0})
            self.assertEqual(self.ceilings(), [5313000, 4900000])
            cpu['set_target'](settings, 4000)
            cpu['disable']()
        self.assertEqual(self.ceilings(), [5313000, 4900000])
        self.assertFalse(cpu['SETTINGS'].exists())
        self.assertEqual(calls, [('enable', '--now'), ('stop',), ('disable',)])

    def test_failed_new_grant_restores_hardware_and_removes_state(self):
        account = SimpleNamespace(pw_name='tester', pw_uid=1701, pw_gid=1707)
        pwd = SimpleNamespace(getpwnam=lambda _: account, getpwall=lambda: [account])
        grp = SimpleNamespace(getgrgid=lambda _: SimpleNamespace(gr_mem=[]))

        def fail_request(*_):
            cpu['reconcile'](4000)
            raise ValueError('simulated failed service response')

        with patch.dict(cpu, pwd=pwd, grp=grp, systemctl=lambda *_: None, request=fail_request):
            with self.assertRaisesRegex(ValueError, 'simulated failed service response'):
                cpu['enable']('tester', 4000)
        self.assertEqual(self.ceilings(), [5313000, 4900000])
        self.assertFalse(cpu['SETTINGS'].exists())

    def test_reject_root_shared_group_and_invalid_limit(self):
        account = SimpleNamespace(pw_name='tester', pw_uid=0, pw_gid=1707)
        pwd = SimpleNamespace(getpwnam=lambda _: account, getpwall=lambda: [account])
        group = SimpleNamespace(gr_mem=['other'])
        grp = SimpleNamespace(getgrgid=lambda _: group)
        with patch.dict(cpu, pwd=pwd, grp=grp):
            with self.assertRaisesRegex(ValueError, 'dedicated primary group'):
                cpu['enable']('tester', None)
            account.pw_uid = 1701
            with self.assertRaisesRegex(ValueError, 'dedicated primary group'):
                cpu['enable']('tester', None)
        with self.assertRaisesRegex(ValueError, '400 to 5313 MHz'):
            cpu['set_target']({'target': 0}, 350)
        self.assertFalse(cpu['SETTINGS'].exists())
        self.assertEqual(self.ceilings(), [5313000, 4900000])


if __name__ == '__main__':
    unittest.main()
