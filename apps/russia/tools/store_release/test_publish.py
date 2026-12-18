"""Regression checks for the store release clients."""
import hashlib
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

from tools.store_release.publish import AppStore, HttpError, Play, RuStore


class PlayCommitTests(unittest.TestCase):
    def client(self, responses):
        client = object.__new__(Play)
        client.call = Mock(side_effect=responses)
        return client

    @patch('tools.store_release.publish.time.sleep')
    def test_pending_processing_retries_the_same_edit(self, sleep):
        error = HttpError(400, 'Some of the Android App Bundle uploads are not completed yet.')
        client = self.client([error, {'id': 'accepted'}])
        self.assertEqual(client.commit_edit('uploaded-edit'), {'id': 'accepted'})
        self.assertEqual(client.call.call_args_list, [
            unittest.mock.call('POST', '/edits/uploaded-edit:commit'),
            unittest.mock.call('POST', '/edits/uploaded-edit:commit'),
        ])
        sleep.assert_called_once_with(20)

    @patch('tools.store_release.publish.time.sleep')
    def test_other_validation_errors_are_not_retried(self, sleep):
        error = HttpError(400, 'Invalid release notes')
        client = self.client([error])
        with self.assertRaises(HttpError):
            client.commit_edit('invalid-edit')
        client.call.assert_called_once()
        sleep.assert_not_called()

    @patch('tools.store_release.publish.time.sleep')
    def test_pending_processing_has_a_bounded_wait(self, sleep):
        error = HttpError(400, 'Some of the Android App Bundle uploads are not completed yet.')
        client = self.client([error, error])
        with self.assertRaises(HttpError):
            client.commit_edit('pending-edit', attempts=2)
        self.assertEqual(client.call.call_count, 2)
        sleep.assert_called_once_with(20)


class PlayIconTests(unittest.TestCase):
    def setUp(self):
        self.client = object.__new__(Play)
        self.client.auth = {}
        self.data = (Path(__file__).resolve().parents[2] / 'store_assets/app_icon_512.png').read_bytes()
        self.digest = hashlib.sha256(self.data).hexdigest()
        self.locales = {'listings': [{'language': x} for x in ['ru-RU', 'en-US', 'kk']]}
        self.ok = {'images': [{'sha256': self.digest}]}

    @patch('tools.store_release.publish.http')
    def test_icon_replaces_only_stale_or_missing_icons(self, upload):
        self.client.call = Mock(side_effect=[self.locales, {'images': [{'sha256': 'old'}]},
                                             {}, self.ok, self.ok, {}, self.ok])
        self.client.sync_icon('draft', self.digest)
        self.assertEqual(upload.call_count, 2)
        self.assertIn('/draft/listings/ru-RU/icon?', upload.call_args_list[0].args[1])
        self.assertIn('/draft/listings/kk/icon?', upload.call_args_list[1].args[1])
        self.assertEqual(upload.call_args.args[-1], self.data)
        self.assertEqual([arg.args[1] for arg in self.client.call.call_args_list
                          if arg.args[0] == 'DELETE'], ['/edits/draft/listings/ru-RU/icon'])

    @patch('tools.store_release.publish.http')
    def test_bad_verification_discards_edit_before_uploading_bundle(self, upload):
        self.client.call = Mock(side_effect=[{'id': 'draft'}, self.locales, {}, {}, {}])
        self.client.upload_resumable = Mock()
        with self.assertRaises(ValueError):
            self.client.publish('unused', {'playIconSha256': self.digest})
        self.client.upload_resumable.assert_not_called()
        self.client.call.assert_called_with('DELETE', '/edits/draft')

    def test_unreviewed_icon_is_not_uploaded(self):
        self.client.call = Mock()
        with self.assertRaises(ValueError):
            self.client.sync_icon('draft', 'mismatch')
        self.client.call.assert_not_called()


class StoreBrandingTests(unittest.TestCase):
    def test_app_store_renames_only_the_editable_listing_with_the_old_name(self):
        client = object.__new__(AppStore)
        client.call = Mock(side_effect=[
            {'data': [
                {'id': 'live', 'attributes': {'state': 'READY_FOR_DISTRIBUTION'}},
                {'id': 'draft', 'attributes': {'state': 'PREPARE_FOR_SUBMISSION'}},
            ]},
            {'data': [
                {'id': 'ru-listing', 'attributes': {'name': 'ПДД Россия 2026: билеты ГИБДД'}},
                {'id': 'en-listing', 'attributes': {'name': 'Russian Driving Test 2027'}},
            ]},
            {},
        ])

        client.update_listing_name('app')

        self.assertEqual(client.call.call_args_list, [
            unittest.mock.call('GET', '/v1/apps/app/appInfos'),
            unittest.mock.call('GET', '/v1/appInfos/draft/appInfoLocalizations', limit=50),
            unittest.mock.call('PATCH', '/v1/appInfoLocalizations/ru-listing', {'data': {
                'type': 'appInfoLocalizations', 'id': 'ru-listing',
                'attributes': {'name': 'ПДД Россия 2027: билеты ГИБДД'}}}),
        ])

    @patch('tools.store_release.publish.FileBody')
    def test_rustore_uses_new_title_when_the_live_version_has_the_old_name(self, _file_body):
        client = object.__new__(RuStore)
        client.versions = Mock(return_value=[
            {'versionStatus': 'ACTIVE', 'appName': 'ПДД 2026: билеты и экзамен'},
        ])
        client.call = Mock(side_effect=[{'body': {'versionId': 123}}, {}, {}])

        client.publish(__file__, {'version': '2.2.17', 'ru': 'Переименование'})

        self.assertEqual(client.call.call_args_list[0], unittest.mock.call(
            'POST', '/public/v1/application/ru.pdd.pdd_app/version', {
                'appName': 'ПДД 2027: билеты и экзамен',
                'whatsNew': 'Переименование', 'publishType': 'INSTANTLY',
            }))
        self.assertEqual(client.call.call_args_list[-1], unittest.mock.call(
            'POST', '/public/v1/application/ru.pdd.pdd_app/version/123/commit'))


if __name__ == '__main__':
    unittest.main()
