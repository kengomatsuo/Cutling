from contextlib import redirect_stdout
import io
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from urllib.error import HTTPError

import indexnow


class Response(io.BytesIO):
    status = 200


class IndexNowReleaseTest(unittest.TestCase):
    def test_release_notifications(self):
        site = "https://example.test"
        home, unchanged, removed, added = (site + path for path in ("/", "/same/", "/old/", "/new/"))
        with TemporaryDirectory() as directory, redirect_stdout(io.StringIO()):
            root = Path(directory)
            dist = root / "site"
            plan = root / "indexnow-plan.json"
            sitemap = dist / "sitemap.xml"
            for url, content in ((home, "before"), (unchanged, "same"), (removed, "old"), (added, "new")):
                page = dist / indexnow.page_path(site, url)
                page.parent.mkdir(parents=True, exist_ok=True)
                page.write_text(content, encoding="utf-8")
            sitemap.write_text(
                f"<urlset><url><loc>{home}</loc></url><url><loc>{unchanged}</loc></url>"
                f"<url><loc>{removed}</loc></url></urlset>", encoding="utf-8"
            )
            with patch.object(indexnow, "published_manifest", return_value=None):
                indexnow.prepare(site, dist, plan)
                with patch.object(indexnow, "urlopen", side_effect=AssertionError("nothing to submit before deployment")):
                    with self.assertRaisesRegex(ValueError, "does not match"):
                        indexnow.notify(site, "key", plan)
            previous = json.loads((dist / indexnow.MANIFEST).read_text())
            with patch.object(indexnow, "published_manifest", return_value=previous):
                with patch.object(indexnow, "published_sitemap", return_value={home}):
                    with patch.object(indexnow, "urlopen", side_effect=AssertionError("nothing to submit for stale sitemap")):
                        with self.assertRaisesRegex(ValueError, "sitemap does not match"):
                            indexnow.notify(site, "key", plan)
                with patch.object(indexnow, "published_sitemap", return_value=set(previous)):
                    with patch.object(indexnow, "urlopen", side_effect=[Response(b"wrong-key")]):
                        with self.assertRaisesRegex(ValueError, "key does not match"):
                            indexnow.notify(site, "key", plan)
                    self.assertTrue(plan.exists())
                    with patch.object(indexnow, "urlopen", side_effect=[Response(b"key"), Response()]) as responses:
                        indexnow.notify(site, "key", plan)
                        payload = json.loads(responses.call_args.args[0].data)
                        self.assertEqual(payload["urlList"], sorted(previous))
                    self.assertFalse(plan.exists())
            (dist / "index.html").write_text("after", encoding="utf-8")
            sitemap.write_text(
                f"<urlset><url><loc>{home}</loc></url><url><loc>{unchanged}</loc></url>"
                f"<url><loc>{added}</loc></url></urlset>", encoding="utf-8"
            )
            with patch.object(indexnow, "published_manifest", return_value=previous):
                indexnow.prepare(site, dist, plan)
                with self.assertRaisesRegex(ValueError, "does not match"):
                    indexnow.notify(site, "key", plan)
            current = json.loads((dist / indexnow.MANIFEST).read_text())
            with patch.object(indexnow, "published_manifest", return_value=current), patch.object(
                    indexnow, "published_sitemap", return_value=set(current)):
                error = HTTPError(indexnow.ENDPOINT, 429, "rate limited", None, None)
                with patch.object(indexnow, "urlopen", side_effect=[Response(b"key"), error]):
                    with self.assertRaises(HTTPError):
                        indexnow.notify(site, "key", plan)
                self.assertTrue(plan.exists())
                indexnow.prepare(site, dist, plan)
                with patch.object(indexnow, "urlopen", side_effect=[Response(b"key"), Response()]) as responses:
                    indexnow.notify(site, "key", plan)
                    payload = json.loads(responses.call_args.args[0].data)
                    self.assertEqual(payload["urlList"], sorted((home, added, removed)))
                self.assertFalse(plan.exists())
                indexnow.prepare(site, dist, plan)
                with patch.object(indexnow, "urlopen", side_effect=AssertionError("nothing to submit")):
                    indexnow.notify(site, "key", plan)
            with patch.object(indexnow, "published_manifest", side_effect=TimeoutError("transient read failure")):
                indexnow.prepare(site, dist, plan)
            self.assertEqual(json.loads(plan.read_text())["urls"], sorted(current))
            with self.assertRaisesRegex(ValueError, "unexpected sitemap URL"):
                indexnow.page_path(site, "https://other.example/")


if __name__ == "__main__":
    unittest.main()
