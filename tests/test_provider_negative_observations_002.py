"""Integrity and scope checks over provider-negative-002; never runs live tests."""
from hashlib import sha256
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'governance' / 'evidence'
ACTIONS_APP_ID = 15368
AUTHORITY_APP_ID = 4864946


def serialized(raw):
    def unique(pairs):
        value = {}
        for key, item in pairs:
            if key in value:
                raise ValueError('duplicate evidence key')
            value[key] = item
        return value
    data = json.loads(raw, object_pairs_hook=unique)
    return json.dumps(data, sort_keys=True, separators=(',', ':'), ensure_ascii=True, allow_nan=False).encode('ascii') + b'\n'


class ProviderNegative002Tests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = json.loads((BASE / 'provider-negative-002.json').read_bytes())
        cls.raw = (BASE / cls.data['response_artifact']['path']).read_bytes()
        cls.programs_raw = (BASE / cls.data['programs_artifact']['path']).read_bytes()
        cls.runs = {r['label']: r for r in json.loads(cls.raw)['runs']}
        cls.programs = json.loads(cls.programs_raw)['programs']

    def rec(self, label, seq):
        found = [r for r in self.runs[label]['records'] if r['sequence'] == seq]
        self.assertEqual(len(found), 1, (label, seq))
        return found[0]

    def obs(self, label, name):
        return self.rec(label, self.data['runs'][label]['observations'][name])

    def body(self, label, name):
        return self.obs(label, name)['response']['body_projection']

    def test_artifact_digests_survive_checkout_line_endings(self):
        for raw, meta in ((self.raw, self.data['response_artifact']), (self.programs_raw, self.data['programs_artifact'])):
            self.assertEqual(sha256(serialized(raw)).hexdigest(), meta['sha256'])
            self.assertEqual(sha256(serialized(raw.replace(b'\n', b'\r\n'))).hexdigest(), meta['sha256'])
        with self.assertRaises(ValueError):
            serialized(b'{"a":1,"a":2}')

    def test_records_are_complete_and_carry_request_ids(self):
        total = 0
        for label, run in self.runs.items():
            self.assertEqual(run['run_id'], self.data['runs'][label]['run_id'])
            seqs = [r['sequence'] for r in run['records']]
            self.assertEqual(seqs, [f'{i:04d}' for i in range(1, len(seqs) + 1)])
            for r in run['records']:
                self.assertIsInstance(r['response']['http_status'], int)
                self.assertTrue(r['response']['headers'].get('x-github-request-id'))
                self.assertIn(r['response']['http_status'], r['intent']['expected_http'])
            total += len(seqs)
        self.assertEqual(total, self.data['response_artifact']['record_count'])

    def test_operator_programs_match_their_runs(self):
        self.assertEqual(set(self.programs), set(self.data['runs']))
        for label, program in self.programs.items():
            digest = sha256(program['source'].encode('utf-8')).hexdigest()
            self.assertEqual(digest, program['sha256'])
            self.assertEqual(digest, self.data['runs'][label]['program_sha256'])

    def test_writes_stay_inside_each_fixture(self):
        for label, run in self.runs.items():
            fixture = self.data['runs'][label].get('fixture')
            for r in run['records']:
                method, endpoint = r['intent']['method'], r['intent']['endpoint']
                if method == 'GET':
                    continue
                self.assertIsNotNone(fixture, (label, endpoint))
                name = fixture['full_name']
                if endpoint == 'orgs/scnehaux/repos':
                    self.assertEqual(r['intent']['body']['name'], name.split('/')[1])
                    continue
                self.assertTrue(endpoint == 'repos/' + name or endpoint.startswith('repos/' + name + '/'), endpoint)
                self.assertEqual(r['intent']['fixture_repository_id'], fixture['id'])
                self.assertNotEqual(method, 'DELETE')

    def test_production_reads_are_unchanged_around_fixture_runs(self):
        for label in ('strict-update', 'strict-control', 'check-source'):
            records = self.runs[label]['records']
            before = [r['response']['body_projection'] for r in records[:4]]
            after = [r['response']['body_projection'] for r in records[-4:]]
            self.assertEqual([r['intent']['endpoint'] for r in records[:4]], [r['intent']['endpoint'] for r in records[-4:]])
            self.assertTrue(all(r['intent']['endpoint'].startswith('repos/scnehaux/codex') for r in records[:4]))
            self.assertEqual(before, after)
            self.assertIs(self.data['runs'][label]['cleanup']['archived'], True)
            self.assertIs(self.data['runs'][label]['cleanup']['repository_deleted'], False)

    def test_behind_main_rejection_is_caused_by_strict_policy(self):
        neg, ok = self.obs('strict-control', 'behind_main_rejected'), self.obs('strict-control', 'same_merge_accepted')
        self.assertEqual(neg['response']['http_status'], 405)
        self.assertEqual(ok['response']['http_status'], 200)
        self.assertEqual(neg['intent']['body'], ok['intent']['body'])
        relaxed = self.obs('strict-control', 'strict_relaxed')['intent']['body']['rules']
        strict = self.rec('strict-control', '0011')['intent']['body']['rules']
        changed = [(a, b) for a, b in zip(strict, relaxed) if a != b]
        self.assertEqual(len(changed), 1)
        a, b = changed[0]
        self.assertIs(a['parameters']['strict_required_status_checks_policy'], True)
        self.assertEqual(dict(a['parameters'], strict_required_status_checks_policy=False), b['parameters'])
        self.assertEqual(self.body('strict-control', 'strict_relaxed_readback')['rules'], relaxed)

    def test_update_branch_moves_head_and_the_new_head_needs_its_own_check(self):
        neg = self.obs('strict-update', 'missing_status_on_new_head_rejected')
        self.assertEqual(neg['response']['http_status'], 405)
        self.assertEqual(self.obs('strict-update', 'behind_main_rejected')['response']['http_status'], 405)
        self.assertNotEqual(neg['intent']['body']['sha'], self.obs('strict-update', 'behind_main_rejected')['intent']['body']['sha'])
        self.assertIs(self.body('strict-update', 'merge_after_status')['merged'], True)

    def test_head_branches_are_deleted_automatically_after_merge(self):
        for label, names in (('strict-update', ('auto_delete_after_first_merge', 'auto_delete_after_second_merge')),
                             ('strict-control', ('auto_delete_after_first_merge', 'auto_delete_after_second_merge')),
                             ('check-source', ('auto_delete_after_merge',))):
            for name in names:
                r = self.obs(label, name)
                self.assertEqual(r['intent']['method'], 'GET')
                self.assertEqual(r['response']['http_status'], 404)
        settings = self.rec('check-source', '0009')['intent']['body']
        self.assertIs(settings['delete_branch_on_merge'], True)

    def test_app_bound_check_rejects_a_same_named_user_status(self):
        neg, ok = self.obs('check-source', 'user_status_rejected_by_app_bound_check'), self.obs('check-source', 'same_merge_accepted')
        self.assertEqual(neg['response']['http_status'], 405)
        self.assertIn('was not set by the expected GitHub app', neg['response']['body_projection']['message'])
        self.assertEqual(ok['response']['http_status'], 200)
        self.assertEqual(neg['intent']['body'], ok['intent']['body'])
        bound = self.rec('check-source', '0011')['intent']['body']['rules']
        unbound = self.obs('check-source', 'binding_removed')['intent']['body']['rules']
        changed = [(a, b) for a, b in zip(bound, unbound) if a != b]
        self.assertEqual(len(changed), 1)
        checks = changed[0][0]['parameters']['required_status_checks']
        self.assertEqual(checks, [{'context': 'Provider Proof Qualification', 'integration_id': ACTIONS_APP_ID}])
        self.assertEqual(changed[0][1]['parameters']['required_status_checks'], [{'context': 'Provider Proof Qualification'}])

    def test_production_ruleset_binding_change_is_exactly_one_field(self):
        before = self.rec('check-source', '0002')['response']['body_projection']
        after = self.body('production-after-binding', 'ruleset')

        def checks(rs):
            return [r for r in rs['rules'] if r['type'] == 'required_status_checks'][0]['parameters']['required_status_checks']
        self.assertEqual(checks(before), [{'context': 'Governance Qualification'},
                                          {'context': 'Codex Governance Authority', 'integration_id': AUTHORITY_APP_ID}])
        self.assertEqual(checks(after), [{'context': 'Governance Qualification', 'integration_id': ACTIONS_APP_ID},
                                         {'context': 'Codex Governance Authority', 'integration_id': AUTHORITY_APP_ID}])
        for rs in (before, after):
            for r in rs['rules']:
                if r['type'] == 'required_status_checks':
                    r['parameters']['required_status_checks'] = [{'context': c['context']} for c in r['parameters']['required_status_checks']]
        self.assertEqual(before, after)
        self.assertEqual(after['bypass_actors'], [])
        effective = self.body('production-after-binding', 'effective_rules')
        self.assertIn({'context': 'Governance Qualification', 'integration_id': ACTIONS_APP_ID},
                      [r for r in effective if r['type'] == 'required_status_checks'][0]['parameters']['required_status_checks'])

    def test_main_history_exceptions_predate_the_ruleset(self):
        hist = self.data['main_history']
        self.assertEqual(hist['first_parent_commits'] - hist['governance_qualification_success_by_actions'], 2)
        self.assertEqual(hist['without_qualification'], list(hist['exceptions'])[:2])
        self.assertEqual(hist['without_merged_pull_request'], list(hist['exceptions']))
        records = self.runs['production-after-binding']['records']
        dates = {r['intent']['endpoint'].split('/')[4]: r for r in records if r['intent']['endpoint'].endswith('/pulls')}
        for commit in hist['without_merged_pull_request']:
            self.assertEqual(dates[commit]['response']['body_projection'], [])
        self.assertTrue(hist['ruleset_created_at'].startswith('2026-09-14'))

    def test_claims_stay_conservative(self):
        claims = self.data['claims']
        for key in ('full_mirror_equivalence_proven', 'effective_enforcement_proven', 'authority_app_scope_widened',
                    'stale_approval_proven', 'production_mutations_performed_by_programs'):
            self.assertIs(claims[key], False, key)
        self.assertIs(claims['production_ruleset_changed_by_owner'], True)
        self.assertEqual(self.data['branch_hygiene']['production_branches'], ['main'])


if __name__ == '__main__':
    unittest.main()
