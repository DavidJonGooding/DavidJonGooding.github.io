#!/usr/bin/env python3
"""Check generated internal links, anchors, images and Orbital Notes RSS; optionally probe external links."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from email.utils import parsedate_to_datetime
from html.parser import HTMLParser
from pathlib import Path
import sys
from urllib.error import HTTPError, URLError
from urllib.parse import unquote, urljoin, urlsplit, urldefrag
from urllib.request import Request, urlopen
from xml.etree import ElementTree

SITE = "https://davegooding.com/"


class Document(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.ids = set()
        self.duplicates = set()
        self.references = []
        self.blank_without_rel = []
        self.events = set()

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if attributes.get("id"):
            identifier = attributes["id"]
            if identifier in self.ids:
                self.duplicates.add(identifier)
            self.ids.add(identifier)
        if tag == "a" and attributes.get("name"):
            self.ids.add(attributes["name"])
        for attribute in ("href", "src", "poster"):
            value = attributes.get(attribute)
            if value:
                self.references.append((tag, attribute, value))
        if tag == "a" and attributes.get("target") == "_blank":
            if "noopener" not in (attributes.get("rel") or "").split():
                self.blank_without_rel.append(attributes.get("href", "(missing href)"))
        if tag == "a" and attributes.get("data-goatcounter-click"):
            self.events.add(attributes["data-goatcounter-click"])


def document_url(path, root):
    relative = path.relative_to(root).as_posix()
    if relative == "index.html":
        return SITE
    if relative.endswith("/index.html"):
        relative = relative[:-len("index.html")]
    return urljoin(SITE, relative)


def internal_file(root, path):
    relative = unquote(path).lstrip("/")
    candidate = (root / relative).resolve()
    if not candidate.is_relative_to(root):
        return None
    if candidate.is_dir():
        candidate = candidate / "index.html"
    if candidate.is_file():
        return candidate
    # Jekyll may emit /slug/index.html for a clean URL without a trailing slash.
    index = candidate / "index.html"
    return index if index.is_file() else None


def load_documents(root):
    documents = {}
    for path in sorted(root.rglob("*.html")):
        html = Document()
        html.feed(path.read_text(encoding="utf-8"))
        html.close()
        documents[path.resolve()] = html
    return documents


def check_reference(root, documents, source, raw, errors, external, hyperlink=False):
    if raw.startswith(("mailto:", "tel:", "data:", "javascript:")):
        return
    try:
        target = urlsplit(urljoin(document_url(source, root), raw))
    except ValueError as exc:
        errors.append(f"{source.relative_to(root)}: invalid URL {raw!r}: {exc}")
        return
    if target.scheme not in ("http", "https"):
        return
    if target.netloc.lower() not in {"davegooding.com", "www.davegooding.com"}:
        if hyperlink:
            external.add(urldefrag(target.geturl())[0])
        return
    file = internal_file(root, target.path)
    if file is None:
        errors.append(f"{source.relative_to(root)}: missing internal target {raw}")
    elif target.fragment and file in documents and unquote(target.fragment) not in documents[file].ids:
        errors.append(f"{source.relative_to(root)}: missing anchor {raw}")


def check_rss(root, documents, errors, external):
    path = root / "orbital-notes.xml"
    try:
        tree = ElementTree.parse(path)
        channel = tree.getroot().find("channel")
        if tree.getroot().tag != "rss" or channel is None:
            raise ValueError("missing RSS channel")
        for key in ("title", "link", "description", "language"):
            if not (channel.findtext(key) or "").strip():
                raise ValueError(f"missing channel {key}")
        link = channel.find("{http://www.w3.org/2005/Atom}link")
        if link is None or link.attrib.get("href") != urljoin(SITE, "orbital-notes.xml"):
            raise ValueError("missing or incorrect feed self-link")
        guids = set()
        dates = []
        items = channel.findall("item")
        for item in items:
            for key in ("title", "link", "description", "guid", "pubDate"):
                if not (item.findtext(key) or "").strip():
                    raise ValueError(f"missing item {key}")
            guid = item.findtext("guid")
            if guid in guids:
                raise ValueError(f"duplicate item GUID {guid}")
            guids.add(guid)
            dates.append(parsedate_to_datetime(item.findtext("pubDate")))
            check_reference(root, documents, path, item.findtext("link"), errors, external, hyperlink=True)
        if dates != sorted(dates, reverse=True):
            raise ValueError("RSS items are not ordered newest first")
        print(f"Checked RSS feed: {len(items)} item(s).")
    except (OSError, ElementTree.ParseError, ValueError, TypeError) as exc:
        errors.append(f"orbital-notes.xml: {exc}")


def check_external(url):
    headers = {"User-Agent": "davegooding.com link checker (GitHub Actions)"}
    # GET is deliberate: some publishers reject HEAD while serving normal GET requests.
    try:
        with urlopen(Request(url, headers=headers, method="GET"), timeout=10) as response:
            return "ok", url, str(response.status)
    except HTTPError as exc:
        # Treat anti-bot, authentication, throttling and transient server errors as inconclusive.
        return ("broken" if exc.code in (404, 410) else "warning"), url, f"HTTP {exc.code}"
    except (URLError, TimeoutError, OSError, ValueError) as exc:
        return "warning", url, str(exc)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--site-dir", default="_site")
    parser.add_argument("--external", action="store_true", help="Also probe external hyperlinks; use on trusted scheduled/manual runs.")
    options = parser.parse_args()
    root = Path(options.site_dir).resolve()
    if not (root / "index.html").is_file():
        print(f"Missing built site at {root}. Build Jekyll first.", file=sys.stderr)
        return 1

    errors, external = [], set()
    documents = load_documents(root)
    for path, doc in documents.items():
        for identifier in sorted(doc.duplicates):
            errors.append(f"{path.relative_to(root)}: duplicate id {identifier}")
        for url in doc.blank_without_rel:
            errors.append(f"{path.relative_to(root)}: new-tab link lacks rel=noopener: {url}")
        for tag, attribute, url in doc.references:
            check_reference(root, documents, path, url, errors, external, hyperlink=tag == "a" and attribute == "href")

    for expected in ("writing/index.html", "research/index.html", "work/index.html", "gallery/index.html", "contact/index.html",
                     "orbital-notes.xml", "robots.txt", "sitemap.xml"):
        if not (root / expected).is_file():
            errors.append(f"Expected generated file missing: {expected}")
    for page in ("index.html", "writing/index.html"):
        doc = documents.get((root / page).resolve())
        if doc and "orbital-notes-subscribe" not in doc.events:
            errors.append(f"{page}: missing newsletter click tracking")
    check_rss(root, documents, errors, external)

    print(f"Checked {len(documents)} HTML pages and found {len(external)} distinct external hyperlinks.")
    if options.external:
        with ThreadPoolExecutor(max_workers=5) as pool:
            for state, url, detail in pool.map(check_external, sorted(external)):
                if state == "broken":
                    errors.append(f"External link {url}: {detail}")
                elif state == "warning":
                    print(f"External link inconclusive: {url}: {detail}")
    else:
        print("External network probing skipped (enabled on scheduled or manual runs).")

    if errors:
        print("\n".join(f"ERROR: {error}" for error in errors), file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
