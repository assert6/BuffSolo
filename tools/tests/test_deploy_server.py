"""Exercise the deployment transaction with fake Docker/SSH; no network access."""
import contextlib
import io
import json
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import deploy_server as deploy


FAKE_COMMAND = r'''
import json, os, pathlib, re, sys
name = pathlib.Path(sys.argv[0]).name
args = sys.argv[1:]
root = pathlib.Path(os.environ['FAKE_ROOT'])
state_path = root / 'state.json'
state = json.loads(state_path.read_text())
def save(): state_path.write_text(json.dumps(state))
def image(path): return re.search(r'^\s*image:\s*(\S+)', pathlib.Path(path).read_text(), re.M).group(1)
if name == 'flock': sys.exit(0)
if name == 'timeout':
    if args[0] == '-k': args = args[2:]
    os.execvp(args[1], args[1:])
if name == 'readlink': print(pathlib.Path(args[-1]).resolve()); sys.exit(0)
if name == 'mv':
    os.replace(args[-2], args[-1])
    if os.environ.get('FAKE_SWITCH_FAILURE') and pathlib.Path(args[-2]).name.startswith('.current-'): sys.exit(1)
    sys.exit(0)
if name == 'ss':
    if os.environ.get('FAKE_ACTIVE'): print('0 0 127.0.0.1:9080 127.0.0.1:12345')
    sys.exit(0)
if args[0] == 'compose':
    if args[1] == 'version': print('2.27.1'); sys.exit(0)
    config = args[args.index('-f') + 1]
    if 'config' in args:
        if '--images' in args: print(image(config))
        elif '--quiet' not in args: print(pathlib.Path(config).read_text())
    elif 'ps' in args: print('fake-new-container' if state['image'].endswith(':new-release') else 'fake-old-container')
    elif 'up' in args:
        state['image'] = image(config); state['config'] = config; save()
        if os.environ.get('FAKE_UP_FAILURE') and 'new-release' in config: sys.exit(1)
elif args[0] == 'inspect':
    field = args[2]
    if '.State.Running' in field: print('true')
    elif '.Config.Image' in field: print(state['image'])
    elif '.RestartCount' in field: print('0')
    elif '.Image' in field: print('sha256:new' if state['image'].endswith(':new-release') else 'sha256:old')
    elif 'config_files' in field: print(state['config'])
    else: print('buffsolo')
elif args[:2] == ['image', 'inspect']: print('sha256:new')
elif args[0] == 'pull':
    if os.environ.get('FAKE_PULL_FAILURE'): sys.exit(1)
elif args[0] == 'logs':
    print('SCRIPT ERROR: test failure' if os.environ.get('FAKE_LOG_ERROR') and state['image'].endswith(':new-release') else 'BUFFSOLO_SERVER_READY ws://0.0.0.0:9080')
'''


class DeployTransactionTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name).resolve()
        self.old = self.root / 'releases/old-release'
        self.old.mkdir(parents=True)
        self.old_image = deploy.REGISTRY + ':old-release'
        (self.old / 'compose.yml').write_text(
            'services:\n  buffsolo:\n    image: ' + self.old_image +
            '\n    environment:\n      LD_PRELOAD: /usr/local/lib/buffsolo/getentropy_compat.so\n'
            '    ports:\n      - "127.0.0.1:9080:9080"\n    restart: unless-stopped\n')
        (self.root / 'current').symlink_to(self.old)
        self.state_path = self.root / 'state.json'
        self.state_path.write_text(json.dumps({'image': self.old_image, 'config': str(self.old / 'compose.yml')}))
        binaries = self.root / 'bin'
        binaries.mkdir()
        for name in ('docker', 'ss', 'flock', 'readlink', 'mv', 'timeout'):
            executable = binaries / name
            executable.write_text('#!' + sys.executable + '\n' + FAKE_COMMAND)
            executable.chmod(0o755)
        self.environment = {**os.environ, 'LC_ALL': 'C', 'FAKE_ROOT': str(self.root), 'PATH': str(binaries) + os.pathsep + os.environ['PATH']}

    def transaction(self, decision='commit\n', **flags):
        with patch.object(deploy, 'REMOTE_ROOT', str(self.root)):
            script = deploy.transaction_script('new-release', deploy.REGISTRY + ':new-release', deploy.REGISTRY + '@sha256:' + 'a' * 64)
        return subprocess.run(['bash', '-c', script], input=decision, text=True,
                              capture_output=True, env={**self.environment, **flags}, timeout=15)

    def assert_old_running(self):
        self.assertEqual(json.loads(self.state_path.read_text())['image'], self.old_image)
        self.assertEqual((self.root / 'current').resolve(), self.old)

    def test_success_preserves_config_and_commits_only_after_verification(self):
        result = self.transaction()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn(deploy.READY, result.stdout)
        self.assertIn(deploy.DONE, result.stdout)
        self.assertEqual((self.root / 'current').resolve(), self.root / 'releases/new-release')
        config = (self.root / 'current/compose.yml').read_text()
        self.assertIn('LD_PRELOAD: /usr/local/lib/buffsolo/getentropy_compat.so', config)
        self.assertIn('127.0.0.1:9080:9080', config)
        self.assertIn(deploy.REGISTRY + ':new-release', config)

    def test_abort_and_eof_restore_old_container_and_current(self):
        for decision in ('abort\n', ''):
            with self.subTest(decision=decision):
                result = self.transaction(decision)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn('BUFFSOLO_DEPLOY_ROLLED_BACK', result.stderr)
                self.assert_old_running()
                import shutil
                shutil.rmtree(self.root / 'releases/new-release')

    def test_startup_failure_rolls_back(self):
        result = self.transaction(FAKE_LOG_ERROR='1')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('BUFFSOLO_DEPLOY_ROLLED_BACK', result.stderr)
        self.assert_old_running()

    def test_failed_container_replacement_rolls_back(self):
        result = self.transaction(FAKE_UP_FAILURE='1')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('BUFFSOLO_DEPLOY_ROLLED_BACK', result.stderr)
        self.assert_old_running()

    def test_failure_after_current_switch_restores_container_and_pointer(self):
        result = self.transaction(FAKE_SWITCH_FAILURE='1')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('BUFFSOLO_DEPLOY_ROLLED_BACK', result.stderr)
        self.assert_old_running()

    def test_closed_ssh_log_pipe_does_not_interrupt_rollback(self):
        with patch.object(deploy, 'REMOTE_ROOT', str(self.root)):
            script = deploy.transaction_script('new-release', deploy.REGISTRY + ':new-release', deploy.REGISTRY + '@sha256:' + 'a' * 64)
        process = subprocess.Popen(['bash', '-c', script], text=True, stdin=subprocess.PIPE,
                                   stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=self.environment)
        try:
            while process.stdout.readline().strip() != deploy.READY:
                self.assertIsNone(process.poll(), 'transaction exited before READY')
            process.stderr.close()
            process.stdin.write('abort\n')
            process.stdin.close()
            process.wait(timeout=15)
            self.assertNotEqual(process.returncode, 0)
            self.assert_old_running()
            self.assertIn('BUFFSOLO_DEPLOY_ROLLED_BACK', (self.root / 'releases/new-release/recovery.log').read_text())
        finally:
            if process.poll() is None:
                process.kill()
                process.wait()
            for stream in (process.stdin, process.stdout, process.stderr):
                stream.close()

    def test_active_connections_prevent_replacement(self):
        result = self.transaction(FAKE_ACTIVE='1')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('活跃连接', result.stderr)
        self.assert_old_running()
        self.assertFalse((self.root / 'releases/new-release').exists())

    def test_pull_failure_does_not_change_old_service(self):
        result = self.transaction(FAKE_PULL_FAILURE='1')
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn(deploy.READY, result.stdout)
        self.assert_old_running()

    def test_existing_release_is_not_overwritten(self):
        (self.root / 'releases/new-release').mkdir()
        result = self.transaction()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('发布目录已存在', result.stderr)
        self.assert_old_running()

    def test_current_must_match_running_image_and_config_path(self):
        for field, value in [('image', deploy.REGISTRY + ':another'), ('config', '/another/compose.yml')]:
            with self.subTest(field=field):
                self.state_path.write_text(json.dumps({'image': self.old_image, 'config': str(self.old / 'compose.yml'), field: value}))
                result = self.transaction()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn('不一致', result.stderr)
                self.assertFalse((self.root / 'releases/new-release').exists())


class LocalPreparationTests(unittest.TestCase):
    def test_timeout_terminates_descendant_credential_helpers(self):
        with tempfile.TemporaryDirectory() as temporary:
            child_file = Path(temporary) / 'child.pid'
            script = (
                'import pathlib, subprocess, sys, time; '
                'p = subprocess.Popen([sys.executable, "-c", '
                '"import signal,time; signal.signal(signal.SIGTERM, signal.SIG_IGN); time.sleep(60)"]); '
                f'pathlib.Path({str(child_file)!r}).write_text(str(p.pid)); time.sleep(60)'
            )
            with contextlib.redirect_stdout(io.StringIO()), self.assertRaises(subprocess.TimeoutExpired):
                deploy.run([sys.executable, '-c', script], capture=True, timeout=1)
            child_pid = int(child_file.read_text())
            for _ in range(20):
                state = subprocess.run(['ps', '-o', 'stat=', '-p', str(child_pid)], capture_output=True, text=True).stdout.strip()
                if not state or state.startswith('Z'):
                    break
                time.sleep(0.05)
            self.assertTrue(not state or state.startswith('Z'), f'child helper still executing: {state}')

    def test_invalid_arguments_reject_shell_metacharacters(self):
        for host, tag, url in [('zcm;whoami', 'new', 'wss://example.com/pvp'),
                               ('zcm', '../x', 'wss://example.com/pvp'),
                               ('zcm', 'new', 'wss://user:password@example.com/pvp')]:
            with self.subTest(host=host, tag=tag, url=url), self.assertRaises(ValueError):
                deploy.validate(host, tag, url)

    def test_ssh_script_is_one_quoted_argument(self):
        script = 'printf "%s" "a\'b;$(invalid)"'
        command = deploy.ssh_command('zcm', script)
        self.assertEqual(shlex.split(command[-1]), ['bash', '-c', script])

    def test_dry_run_never_runs_commands_or_freezes_files(self):
        with patch.object(deploy.subprocess, 'run') as run, patch.object(deploy.subprocess, 'Popen') as popen, patch.object(deploy, 'freeze_source') as freeze:
            with contextlib.redirect_stdout(io.StringIO()):
                deploy.main(['--dry-run', '--tag', 'test-release'])
            run.assert_not_called()
            popen.assert_not_called()
            freeze.assert_not_called()

    def test_zero_exit_engine_error_is_rejected(self):
        with self.assertRaises(RuntimeError):
            deploy.verify_output('SCRIPT ERROR: bad\nPVP_COMBAT_TEST: 1 checks, 0 failures', 'PVP_COMBAT_TEST:')

    def test_freeze_excludes_credentials_caches_and_logs_and_rejects_links(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary) / 'source'
            stage = Path(temporary) / 'stage'
            for folder in ('godot', 'server'):
                (root / folder).mkdir(parents=True)
            (root / 'godot/project.godot').write_text('source')
            (root / 'godot/export_credentials.cfg').write_text('secret')
            (root / 'godot/.godot').mkdir()
            (root / 'godot/.godot/cache').write_text('cache')
            (root / 'server/runtime.log').write_text('log')
            deploy.freeze_source(root, stage)
            self.assertTrue((stage / 'godot/project.godot').exists())
            self.assertFalse((stage / 'godot/export_credentials.cfg').exists())
            self.assertFalse((stage / 'godot/.godot').exists())
            self.assertFalse((stage / 'server/runtime.log').exists())
            (root / 'server/link').symlink_to('/etc/passwd')
            with self.assertRaises(RuntimeError):
                deploy.freeze_source(root, Path(temporary) / 'another-stage')


if __name__ == '__main__':
    unittest.main()
