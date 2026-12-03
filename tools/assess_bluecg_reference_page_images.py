"""Assess only the four already-cited guide pages for28 missing associations."""
import concurrent.futures
from html.parser import HTMLParser
import hashlib
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
PAGES = OUT / 'Reference Page Recovery'
sys.path.insert(0, str(ROOT / 'tools'))
from retrieve_bluecg_pet_references import retrieve


class PageImages(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.stack = []
        self.images = []
        self.tables = []
        self.boxes = []

    def handle_starttag(self, tag, attrs):
        node = dict(tag=tag, attrs=dict(attrs), text='')
        if tag == 'div' and 'mu__closebox' in node['attrs'].get('class', '').split():
            node['box_label'] = ''
            self.boxes.append(node)
        if tag == 'table':
            node['images'] = []
            self.tables.append(node)
        if tag == 'img':
            url = node['attrs'].get('data-original') or node['attrs'].get('data-src') or node['attrs'].get('src', '')
            if url.startswith('https://cdn.gamerch.com/contents/wiki/3759/entry/') and url.endswith('.gif'):
                image = dict(url=url, line=self.getpos()[0], ancestor_variant_sections=[x['box_label'] for x in self.stack if 'box_label' in x])
                self.images.append(image)
                for ancestor in self.stack:
                    if ancestor['tag'] == 'table':
                        ancestor['images'].append(image)
        if tag not in {'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link', 'meta', 'param', 'source', 'track', 'wbr'}:
            self.stack.append(node)

    def handle_endtag(self, tag):
        for index in range(len(self.stack) - 1, -1, -1):
            if self.stack[index]['tag'] == tag:
                self.stack = self.stack[:index]
                break

    def handle_data(self, data):
        for node in self.stack:
            if node['tag'] == 'table':
                node['text'] += data
        if self.stack and self.stack[-1]['tag'] == 'a' and 'mu__closebox--icon' in self.stack[-1]['attrs'].get('class', '').split():
            for node in reversed(self.stack):
                if 'box_label' in node:
                    node['box_label'] += data
                    break


def main():
    availability = json.loads((PAGES / 'page-availability.json').read_text())
    pins = {}
    for folder in ['pet-stats-expansion-20261030', 'pet-stats-remaining-20261030']:
        for row in json.loads((ROOT.parent / 'Magic Power/research' / folder / 'reference-images.json').read_text()):
            if row.get('imageSha256'):
                pins.setdefault(row['image'], set()).add(row['imageSha256'])
    pages = []
    downloads = {}
    for page in availability['pages']:
        if page['status'] != 'fresh_same_known_page_pinned':
            continue
        path = ROOT / page['path']
        raw = path.read_bytes()
        assert hashlib.sha256(raw).hexdigest() == page['sha256']
        parser = PageImages()
        parser.feed(raw.decode('utf-8'))
        actions = [table for table in parser.tables if '寵物動作' in table['text']]
        result = dict(page=page['url'], html_sha256=page['sha256'], fresh_revision=True,
                      requested_names=page['names'], variant_section_labels=[x['box_label'].strip() for x in parser.boxes],
                      images=parser.images,
                      action_tables=[dict(labels=' '.join(table['text'].split()), images=table['images']) for table in actions],
                      association_status='One common lead image precedes all four named variant sections. The action table is in a separate unnamed closebox outside all named variant sections; no separate per-variant artwork is supplied. This recovers common species art references for28 missing names, but does not invent original appearance IDs or pet numbers.')
        pages.append(result)
        for image in parser.images:
            url = image['url']
            row = downloads.setdefault(url, dict(url=url, names=set(), source_pages=set(), expected_sha256=sorted(pins.get(url, set()))))
            row['names'].update(page['names'])
            row['source_pages'].add(page['url'])
    (PAGES / 'dom-image-assessment.json').write_text(json.dumps(dict(pages=pages), ensure_ascii=False, indent=2) + '\n')
    rows = []
    for row in downloads.values():
        row['names'] = sorted(row['names'])
        row['source_pages'] = sorted(row['source_pages'])
        rows.append(row)
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        retrieved = list(pool.map(retrieve, rows))
    report = dict(scope='Only GIFs explicitly present in the four exact known guide pages; archived idle-image hashes remain mandatory. Other action GIFs are fresh pinned evidence and do not assign variant identities.', images=retrieved)
    (PAGES / 'image-retrieval.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps(dict(pages=len(pages), names=sum(len(x['requested_names']) for x in pages),
                          urls=len(retrieved), statuses={status: sum(x['status'] == status for x in retrieved) for status in sorted({x['status'] for x in retrieved})}), ensure_ascii=False))


if __name__ == '__main__':
    main()
