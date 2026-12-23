import unittest

from snapshot import parse_services, parse_sockets


class SocketTests(unittest.TestCase):
    def test_established_with_owner_and_counters(self):
        text = 'tcp ESTAB 0 0 10.0.0.2:1234 1.1.1.1:443 users:(("browser",pid=42,fd=9)) ino:4 sk:abc bytes_acked:220 bytes_received:400\n'
        row = parse_sockets(text)[0]
        self.assertEqual((row['process'], row['pid'], row['cookie']), ('browser', 42, 'abc'))
        self.assertEqual((row['sent'], row['received']), (220, 400))

    def test_unknown_and_unconnected(self):
        text = ('udp ESTAB 0 0 10.0.0.2:68 10.0.0.1:67\n'
                'udp UNCONN 0 0 0.0.0.0:53 0.0.0.0:*\n'
                'tcp LISTEN 0 10 0.0.0.0:80 0.0.0.0:*\n')
        rows = parse_sockets(text)
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]['process'], 'Unknown process')
        self.assertEqual(rows[0]['scope'], 'local')
        self.assertIsNone(rows[0]['received'])

    def test_ipv6_and_missing_fields(self):
        rows = parse_sockets('tcp ESTAB 0 0 [::1]:345 [::1]:443\ninvalid\n')
        self.assertEqual(rows[0]['remote'], '[::1]:443')
        self.assertIsNone(rows[0]['cookie'])


class ServiceTests(unittest.TestCase):
    def test_system_includes_enabled_inactive_and_running_units(self):
        enabled = 'z.service enabled disabled\na.service enabled-runtime enabled\n'
        running = 'z.service loaded active running Last service\nb.service loaded active running Running only\n'
        rows = parse_services(enabled, running, True)
        self.assertEqual([row['name'] for row in rows], ['a.service', 'b.service', 'z.service'])
        self.assertEqual(rows[0]['active'], 'unknown')
        self.assertEqual(rows[0]['unit_state'], 'enabled-runtime')
        self.assertEqual(rows[1]['unit_state'], 'unknown')
        self.assertEqual(rows[2]['description'], 'Last service')

    def test_user_includes_only_enabled_units(self):
        enabled = 'a.service enabled disabled\nx.service disabled enabled\n'
        running = 'a.service loaded active running A\nb.service loaded active running B\n'
        rows = parse_services(enabled, running, False)
        self.assertEqual([row['name'] for row in rows], ['a.service'])
        self.assertEqual(rows[0]['sub'], 'running')

    def test_skips_invalid_lines(self):
        self.assertEqual(parse_services('broken\nfoo.socket enabled enabled\n', 'broken\n', True), [])


if __name__ == '__main__':
    unittest.main()
