"""Release notes: a version that fixes something says so in its introduction, not only under Fixed.

The owner's rule: every changelog names each fixed bug under "## Fixed", and the fixes are the most important part,
so the introduction (the text the GitHub release, the website's Latest release block and the release notes page show
first) must mention them too. Checked for every release from 0.6.116 on; older notes are history and stay as published.
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
NOTES = ROOT / 'release-notes'
FIRST_CHECKED = (0, 6, 116)
NAME = re.compile(r'^ref-(\d+)\.(\d+)\.(\d+)(-[A-Za-z_]+)?\.md$')


def checked_notes():
    for path in sorted(NOTES.glob('ref-*.md')):
        match = NAME.match(path.name)
        if match and tuple(int(part) for part in match.groups()[:3]) >= FIRST_CHECKED:
            yield path


def sections(text):
    intro, _, rest = text.partition('\n## ')
    found = {}
    for block in ('## ' + rest).split('\n## ')[0:] if rest else []:
        title, _, body = block.lstrip('# ').partition('\n')
        found[title.strip()] = body
    return intro, found


class ReleaseNotesTests(unittest.TestCase):
    def test_there_are_checked_notes(self):
        self.assertTrue(list(checked_notes()))

    def test_fixes_are_listed_and_named_in_the_introduction(self):
        for path in checked_notes():
            with self.subTest(path.name):
                intro, found = sections(path.read_text(encoding='utf-8'))
                fixed = [line for line in found.get('Fixed', '').splitlines() if line.startswith('- ')]
                if not fixed:
                    continue
                for line in fixed:
                    self.assertRegex(line, r'^- \*\*.+\*\*', 'every fix starts with a bold name of the bug')
                self.assertRegex(intro, r'(?i)\bfix', 'the introduction must say what the version fixes')
                count = re.search(r'(?i)fixes (\w+) ', intro)
                if count and count.group(1).isdigit():
                    self.assertEqual(int(count.group(1)), len(fixed))
                words = {'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8,
                         'nine': 9, 'ten': 10, 'eleven': 11, 'twelve': 12}
                if count and count.group(1).lower() in words:
                    self.assertEqual(words[count.group(1).lower()], len(fixed), 'the count in the introduction')


if __name__ == '__main__':
    unittest.main()
