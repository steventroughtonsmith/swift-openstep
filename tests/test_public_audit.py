#!/usr/bin/env python3
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.
"""Exercise the source-release gate against isolated accidental-leak fixtures."""
import importlib.util
from pathlib import Path
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('public_audit', ROOT/'scripts/audit-public.py')
audit = importlib.util.module_from_spec(spec)
spec.loader.exec_module(audit)


class PublicAuditTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix='openstep-release-audit-')
        self.root = Path(self.directory.name)

    def tearDown(self):
        self.directory.cleanup()

    def write(self, name, content='source\n'):
        path = self.root/name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)
        return path

    def test_regular_source_is_allowed(self):
        self.write('README.md', '# Example\n')
        self.write('Runtime/Probe.c', 'int example(void) { return 0; }\n')
        self.assertEqual(audit.audit_tree(self.root, strict=True), [])

    def test_strict_mode_rejects_sdk_and_generated_directories(self):
        for name in ['SDK/Headers.h', 'build/output.c', '__pycache__/cache.py']:
            self.write(name)
        self.assertEqual(audit.audit_tree(self.root), [])
        self.assertEqual(len(audit.audit_tree(self.root, strict=True)), 3)

    def test_assets_and_object_files_are_rejected(self):
        for name in ['artwork.png', 'layout.psd', 'compiled.o', 'archive.tar.gz', '.DS_Store']:
            self.write(name)
        self.assertEqual(len(audit.audit_tree(self.root)), 5)

    def test_private_directories_and_credentials_are_rejected(self):
        for name in ['Private/note.md', 'samples/source.swift', '.local/config.json', '.env', '.env.local']:
            self.write(name)
        self.assertTrue(audit.audit_tree(self.root))

    def test_personal_paths_and_network_addresses_are_rejected(self):
        home = '/' + 'Users' + '/example/sdk'
        address = '.'.join(str(value) for value in (10, 23, 45, 67))
        self.write('settings.md', home+'\n'+address+'\n')
        errors = audit.audit_tree(self.root)
        self.assertTrue(any('home path' in error for error in errors))
        self.assertTrue(any('deployment address' in error for error in errors))

    def test_binary_content_and_private_keys_are_rejected(self):
        self.write('binary.h', 'text\0data')
        self.write('key.txt', '-----'+'BEGIN RSA PRIVATE KEY'+'-----\n')
        errors = audit.audit_tree(self.root)
        self.assertTrue(any('binary content' in error for error in errors))
        self.assertTrue(any('private key' in error for error in errors))

    def test_symlinks_are_rejected(self):
        source = self.write('source.c')
        (self.root/'linked.c').symlink_to(source)
        self.assertTrue(any('symlinks' in error for error in audit.audit_tree(self.root)))


if __name__ == '__main__':
    unittest.main()
