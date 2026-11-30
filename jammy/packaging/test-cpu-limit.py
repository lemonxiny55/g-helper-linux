import runpy
import tempfile
import threading
import unittest
from pathlib import Path
from unittest.mock import patch


cpu = runpy.run_path(str(Path(__file__).with_name('cpu-limit.py')))['reconcile'].__globals__


class CpuLimitTest(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        root = Path(scratch.name)
        self.policies = root / 'cpufreq'
        self.profile = root / 'profile'
        cpu.update(CPUFREQ=self.policies, PROFILE=self.profile, RUNTIME=root, SETTINGS=root / 'settings.json')
        self.profile.write_text('balanced\n')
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


if __name__ == '__main__':
    unittest.main()
