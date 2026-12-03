#!/usr/bin/env python3
"""Cache public BlueCG quest-guide evidence; never infer private server data."""
import argparse
import concurrent.futures
import hashlib
import json
import re
import unicodedata
import urllib.request
from html.parser import HTMLParser
from pathlib import Path

INDEX = "https://guide.bluecg.net/blue-cg/452863"
OUTPUT = Path("build/Other Files/Asset Toolkit/East Gate Survival/BlueCG Source")


class Tables(HTMLParser):
    def __init__(self):
        super().__init__()
        self.tables, self.table, self.row, self.cell = [], None, None, None

    def handle_starttag(self, tag, attrs):
        if tag == "table":
            self.table = []
        elif tag == "tr" and self.table is not None:
            self.row = []
        elif tag in ("td", "th") and self.row is not None:
            self.cell = {"text": "", "links": []}
        elif tag == "a" and self.cell is not None:
            href = dict(attrs).get("href", "")
            if re.fullmatch(r"https://guide\.bluecg\.net/blue-cg/\d+", href):
                self.cell["links"].append(href)

    def handle_data(self, data):
        if self.cell is not None:
            self.cell["text"] += data

    def handle_endtag(self, tag):
        if tag in ("td", "th") and self.cell is not None:
            self.cell["text"] = " ".join(self.cell["text"].split())
            self.row.append(self.cell)
            self.cell = None
        elif tag == "tr" and self.row is not None:
            self.table.append(self.row)
            self.row = None
        elif tag == "table" and self.table is not None:
            self.tables.append(self.table)
            self.table = None


def parse(html):
    parser = Tables()
    parser.feed(html)
    return parser.tables


def quest_links(html):
    quests = {}
    for table in parse(html):
        if not table:
            continue
        headers = [c["text"] for c in table[0]]
        if "王戰有無" not in headers:
            continue
        boss_column = headers.index("王戰有無")
        for row in table[1:]:
            if len(row) <= boss_column or not row[0]["links"]:
                continue
            marker = unicodedata.normalize("NFKC", row[boss_column]["text"]).upper()
            if marker in ("O", "○", "有"):
                quests[row[0]["links"][0]] = row[0]["text"]
    # Boss-gated jobs are a separate table without the yes/no column.
    for table in parse(html):
        for row in table:
            for cell in row:
                if cell["text"] in ("忍者就職", "舞者就職", "巫師就職") and cell["links"]:
                    quests[cell["links"][0]] = cell["text"]
    return quests


def boss_tables(html):
    formations = []
    for number, table in enumerate(parse(html)):
        if not table:
            continue
        header_row = next((i for i, row in enumerate(table)
                           if all(h in [c["text"] for c in row] for h in ("名稱", "等級", "數量"))), None)
        if header_row is None:
            continue
        headers = [c["text"] for c in table[header_row]]
        rows = []
        for row in table[header_row + 1:]:
            # Do not guess missing levels or expand ambiguous HTML rowspans.
            if len(row) != len(headers):
                continue
            fields = {h: c["text"] for h, c in zip(headers, row)}
            levels = [int(x) for x in re.findall(r"\d+", fields["等級"])]
            rows.append({"name": fields["名稱"], "level_text": fields["等級"],
                         "levels": levels, "count": fields["數量"]})
        if rows:
            formations.append({"table": number, "members": rows})
    return formations


def read_page(url, path):
    if path.exists() and path.stat().st_size:
        return path.read_bytes()
    with urllib.request.urlopen(url, timeout=25) as response:
        data = response.read()
    if b"<table" not in data:
        raise ValueError("No guide tables returned")
    path.write_bytes(data)
    return data


def audit():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    index = read_page(INDEX, OUTPUT / "quest-index.html").decode("utf-8")
    quests = quest_links(index)

    def fetch(item):
        url, title = item
        record = {"url": url, "quest": title}
        try:
            data = read_page(url, OUTPUT / (url.rsplit("/", 1)[1] + ".html"))
            record.update(sha256=hashlib.sha256(data).hexdigest(),
                          formations=boss_tables(data.decode("utf-8")))
        except Exception as error:
            record["error"] = str(error)
        return record

    records = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        for record in pool.map(fetch, quests.items()):
            records.append(record)
            if len(records) % 20 == 0:
                print("BlueCG guide pages", len(records), "/", len(quests), flush=True)
    result = {"index": INDEX, "scope": "Published player-maintained quest guide linked by BlueCG; not server source or a complete boss list.",
              "limitations": "First table member is a candidate lead, not a recovered boss flag. Missing levels and rowspan rows are not inferred. Phases and repeated fights require manual encounter matching. Native runtime coverage is separate.",
              "pages": records}
    (OUTPUT / "published-boss-evidence.json").write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n")
    print("BLUECG_EVIDENCE pages=%d errors=%d formations=%d" %
          (len(records), sum("error" in r for r in records), sum(len(r.get("formations", [])) for r in records)))


def self_test():
    html = '<table><tr><th>任務</th><th>王戰有無</th></tr><tr><td><a href="https://guide.bluecg.net/blue-cg/123">Boss</a></td><td>Ｏ</td></tr><tr><td><a href="https://guide.bluecg.net/blue-cg/456">No boss</a></td><td>Ｘ</td></tr></table>'
    assert "https://guide.bluecg.net/blue-cg/123" in quest_links(html)
    assert "https://guide.bluecg.net/blue-cg/456" not in quest_links(html)
    html = '<table><tr><td colspan="3">BOSS資訊</td></tr><tr><th>名稱</th><th>等級</th><th>數量</th></tr><tr><td>Boss</td><td>40~45</td><td>1</td></tr><tr><td>Unknown</td><td></td><td>2</td></tr></table>'
    rows = boss_tables(html)[0]["members"]
    assert rows[0]["levels"] == [40, 45] and rows[1]["levels"] == []
    print("BlueCG evidence parser self-check passed")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    self_test() if args.self_test else audit()
