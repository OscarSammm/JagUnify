import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'src'))
from citation_formatter import format_citations, REFUSAL_MSG

def node(url='https://catalog.tamusa.edu/academic/'):
    return SimpleNamespace(metadata={'source_url':url}, score=0.8, get_content=lambda:'Catalog evidence')

def response(answer, nodes=None):
    return SimpleNamespace(response=answer, source_nodes=[node()] if nodes is None else nodes)

class CitationSafety(unittest.TestCase):
    def test_valid(self):
        self.assertEqual(format_citations(response('Answer [1]'))['sources'][0]['id'], 1)
    def test_remap(self):
        self.assertEqual(format_citations(response('Answer [2]', [node(),node()]))['answer'], 'Answer [1]')
    def test_invalid(self):
        for answer in ['Answer [99]', 'Answer [0]', 'Answer [1] [99]', 'Answer [fake]', 'Answer']:
            with self.subTest(answer=answer):
                self.assertEqual(format_citations(response(answer))['answer'], REFUSAL_MSG)
    def test_untrusted_url(self):
        for url in ['https://evil.example', 'https://catalog.tamusa.edu.evil.example', 'javascript:alert(1)', '']:
            self.assertEqual(format_citations(response('Answer [1]', [node(url)]))['answer'], REFUSAL_MSG)
    def test_no_sources(self):
        self.assertEqual(format_citations(response('Answer [1]', []))['answer'], REFUSAL_MSG)
    def test_empty_answer(self):
        self.assertEqual(format_citations(response(None))['answer'], REFUSAL_MSG)
    def test_refusal(self):
        self.assertEqual(format_citations(response('I am sorry'))['answer'], REFUSAL_MSG)

if __name__ == '__main__': unittest.main()
