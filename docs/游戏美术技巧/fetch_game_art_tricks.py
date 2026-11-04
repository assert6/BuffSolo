#!/usr/bin/env python3
"""Convert downloaded Game Art Tricks HTML files to clean Markdown.

Only the article title and the contents of ``div.entry-content`` are kept.
Navigation, footer, comments, cookie notices, and other page chrome are omitted.
After every file has converted successfully, the source HTML files are deleted.

Requires Pandoc: https://pandoc.org/
"""

from __future__ import annotations

import argparse
from html import escape
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile


DEFAULT_DIRECTORY = Path(__file__).resolve().parent


class ArticleParser(HTMLParser):
    """Extract the article title and raw HTML inside ``.entry-content``."""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=False)
        self.title_parts: list[str] = []
        self.content_parts: list[str] = []
        self._in_title = False
        self._content_div_depth = 0
        self._ignored_tags: list[str] = []
        self._media: list[dict[str, str]] = []

    _IGNORED_WITH_CONTENT = {"script", "style", "noscript"}
    _MEDIA_LABELS = {"video": "Video", "audio": "Audio", "iframe": "Embedded content"}
    _KEPT_ATTRIBUTES = {
        "a": {"href", "title"},
        "img": {"src", "alt", "title"},
        "ol": {"start"},
        "blockquote": {"cite"},
        "td": {"colspan", "rowspan"},
        "th": {"colspan", "rowspan"},
    }
    _START_REPLACEMENTS = {"figure": "", "figcaption": "<p><em>"}
    _END_REPLACEMENTS = {"figure": "", "figcaption": "</em></p>"}

    @staticmethod
    def _classes(attrs: list[tuple[str, str | None]]) -> set[str]:
        value = dict(attrs).get("class") or ""
        return set(value.split())

    @property
    def in_content(self) -> bool:
        return self._content_div_depth > 0

    @classmethod
    def _clean_starttag(cls, tag: str, attrs: list[tuple[str, str | None]]) -> str:
        if tag in cls._START_REPLACEMENTS:
            return cls._START_REPLACEMENTS[tag]
        kept = cls._KEPT_ATTRIBUTES.get(tag, set())
        rendered = []
        for name, value in attrs:
            if name not in kept or value is None:
                continue
            rendered.append(f' {name}="{escape(value, quote=True)}"')
        return f"<{tag}{''.join(rendered)}>"

    def _finish_media(self, tag: str) -> bool:
        if not self._media or tag != self._media[-1]["tag"]:
            return False
        media = self._media.pop()
        if media.get("src"):
            label = self._MEDIA_LABELS[media["tag"]]
            href = escape(media["src"], quote=True)
            self.content_parts.append(f'<p><a href="{href}">{label}</a></p>')
        return True

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        classes = self._classes(attrs)
        if tag == "a" and "header-title" in classes:
            self._in_title = True

        if tag == "div" and "entry-content" in classes and not self.in_content:
            self._content_div_depth = 1
            return

        # Several old posts contain malformed/unclosed divs. These structural
        # elements are reliable hard boundaries even when entry-content's div
        # nesting cannot be balanced by HTMLParser.
        if self.in_content and (
            (tag == "div" and "comments-link" in classes)
            or (tag == "footer" and "entry-meta" in classes)
        ):
            self._content_div_depth = 0
            self._ignored_tags.clear()
            self._media.clear()
            return

        if self.in_content:
            if self._ignored_tags:
                if tag in self._IGNORED_WITH_CONTENT:
                    self._ignored_tags.append(tag)
                return
            if tag in self._IGNORED_WITH_CONTENT:
                self._ignored_tags.append(tag)
                return
            if self._media:
                if tag == "source" and not self._media[-1].get("src"):
                    self._media[-1]["src"] = dict(attrs).get("src") or ""
                return
            if tag in self._MEDIA_LABELS:
                self._media.append({"tag": tag, "src": dict(attrs).get("src") or ""})
                return
            if tag == "div":
                self._content_div_depth += 1
            self.content_parts.append(self._clean_starttag(tag, attrs))

    def handle_startendtag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        if not self.in_content or self._ignored_tags:
            return
        if self._media:
            if tag == "source" and not self._media[-1].get("src"):
                self._media[-1]["src"] = dict(attrs).get("src") or ""
            return
        if tag in self._MEDIA_LABELS:
            source = dict(attrs).get("src") or ""
            if source:
                label = self._MEDIA_LABELS[tag]
                self.content_parts.append(
                    f'<p><a href="{escape(source, quote=True)}">{label}</a></p>'
                )
            return
        self.content_parts.append(self._clean_starttag(tag, attrs))

    def handle_endtag(self, tag: str) -> None:
        if tag == "a" and self._in_title:
            self._in_title = False

        if not self.in_content:
            return
        if self._ignored_tags:
            if tag == self._ignored_tags[-1]:
                self._ignored_tags.pop()
            return
        if self._finish_media(tag):
            return
        if self._media:
            return
        if tag == "div":
            self._content_div_depth -= 1
            if not self.in_content:
                return
        self.content_parts.append(self._END_REPLACEMENTS.get(tag, f"</{tag}>"))

    def handle_data(self, data: str) -> None:
        if self._in_title:
            self.title_parts.append(data)
        if self.in_content and not self._ignored_tags and not self._media:
            self.content_parts.append(data)

    def handle_entityref(self, name: str) -> None:
        value = f"&{name};"
        if self._in_title:
            self.title_parts.append(value)
        if self.in_content and not self._ignored_tags and not self._media:
            self.content_parts.append(value)

    def handle_charref(self, name: str) -> None:
        value = f"&#{name};"
        if self._in_title:
            self.title_parts.append(value)
        if self.in_content and not self._ignored_tags and not self._media:
            self.content_parts.append(value)

    def handle_comment(self, data: str) -> None:
        # HTML comments are implementation details, not article content.
        return

    def handle_decl(self, decl: str) -> None:
        if self.in_content:
            self.content_parts.append(f"<!{decl}>")

    def result(self, source: Path) -> tuple[str, str]:
        title = " ".join("".join(self.title_parts).split())
        content = "".join(self.content_parts).strip()
        if not title:
            raise ValueError(f"article title not found in {source.name}")
        if not content:
            raise ValueError(f"div.entry-content not found or empty in {source.name}")
        return title, content


def extract_article(source: Path) -> tuple[str, str]:
    parser = ArticleParser()
    parser.feed(source.read_text(encoding="utf-8", errors="replace"))
    parser.close()
    return parser.result(source)


def html_to_markdown(title: str, content: str, pandoc: str, source: Path) -> str:
    # Supplying the title as HTML lets Pandoc escape any Markdown punctuation in
    # it correctly. GFM keeps unsupported rich elements (such as video) as raw
    # HTML, while normal paragraphs, images, lists, and links become Markdown.
    fragment = f"<h1>{escape(title)}</h1>\n{content}"
    result = subprocess.run(
        [
            pandoc,
            "--from=html",
            "--to=gfm",
            "--wrap=none",
            "--markdown-headings=atx",
        ],
        input=fragment,
        text=True,
        capture_output=True,
        check=False,
    )
    if result.returncode != 0:
        detail = result.stderr.strip() or f"Pandoc exited with {result.returncode}"
        raise RuntimeError(f"failed to convert {source.name}: {detail}")
    markdown = result.stdout.strip()
    if not markdown.startswith("# "):
        raise RuntimeError(f"converted Markdown has no title: {source.name}")
    return strip_page_chrome(markdown) + "\n"


def strip_page_chrome(markdown: str) -> str:
    """Remove old-template footer/comment content leaked by malformed HTML."""
    markers = (
        re.search(
            r"(?m)^\[\d+\s+(?:Replies?|Comments?)\]\([^\n]*#comments[^\n]*\)\s*$",
            markdown,
        ),
        re.search(
            r"(?m)^!\[\]\(https://data\.simonschreibt\.de/assets/"
            r"supportsimon_achievement_logo_01\.png\)\s*$",
            markdown,
        ),
        re.search(r"(?m)^### Post navigation\s*$", markdown),
    )
    positions = [match.start() for match in markers if match is not None]
    if positions:
        markdown = markdown[: min(positions)]

    # Pandoc preserves otherwise harmless div wrappers from legacy layouts.
    # Once footer content is cut, discard wrappers stranded at the very end.
    previous = None
    markdown = markdown.rstrip()
    while markdown != previous:
        previous = markdown
        markdown = re.sub(r"(?:\n\s*</?div(?:\s[^>]*)?>\s*)$", "", markdown).rstrip()
    return markdown


def atomic_write(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary_path: Path | None = None
    try:
        with tempfile.NamedTemporaryFile(
            mode="w",
            encoding="utf-8",
            dir=path.parent,
            prefix=f".{path.name}.",
            delete=False,
        ) as temporary:
            temporary.write(content)
            temporary_path = Path(temporary.name)
        temporary_path.replace(path)
    finally:
        if temporary_path is not None and temporary_path.exists():
            temporary_path.unlink()


def update_manifest(directory: Path, markdown_sizes: dict[str, int]) -> None:
    path = directory / "manifest.json"
    if not path.exists():
        return
    records = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(records, list):
        raise ValueError("manifest.json must contain a JSON array")

    for record in records:
        if not isinstance(record, dict):
            continue
        filename = record.get("file")
        if not isinstance(filename, str):
            continue
        if filename.endswith(".html"):
            markdown_name = str(Path(filename).with_suffix(".md"))
        elif filename.endswith(".md"):
            markdown_name = filename
        else:
            continue
        if markdown_name not in markdown_sizes:
            continue
        record["file"] = markdown_name
        record["status"] = "converted-to-markdown"
        record.pop("bytes", None)
        record["markdown_bytes"] = markdown_sizes[markdown_name]

    atomic_write(path, json.dumps(records, ensure_ascii=False, indent=2) + "\n")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "directory",
        nargs="?",
        type=Path,
        default=DEFAULT_DIRECTORY,
        help="directory containing downloaded HTML files (default: script directory)",
    )
    parser.add_argument(
        "--keep-html",
        action="store_true",
        help="keep source HTML files after successful conversion",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="validate extraction and list outputs without writing or deleting files",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    directory = args.directory.resolve()
    sources = sorted(directory.glob("*.html"))
    if not sources:
        raise SystemExit(f"no HTML files found in {directory}")

    pandoc = shutil.which("pandoc")
    if pandoc is None and not args.dry_run:
        raise SystemExit("Pandoc is required; install it with: brew install pandoc")

    converted: list[tuple[Path, Path]] = []
    markdown_sizes: dict[str, int] = {}
    for position, source in enumerate(sources, start=1):
        title, content = extract_article(source)
        destination = source.with_suffix(".md")
        if args.dry_run:
            print(f"[{position}/{len(sources)}] {source.name} -> {destination.name}: {title}")
            continue

        assert pandoc is not None
        markdown = html_to_markdown(title, content, pandoc, source)
        atomic_write(destination, markdown)
        markdown_sizes[destination.name] = len(markdown.encode("utf-8"))
        converted.append((source, destination))
        print(f"[{position}/{len(sources)}] converted: {destination.name}")

    if args.dry_run:
        print(f"validated {len(sources)} article(s); no files changed")
        return 0

    # Update all outputs and metadata before removing any source file. If an
    # earlier conversion fails, every original HTML file remains available.
    update_manifest(directory, markdown_sizes)
    if not args.keep_html:
        for source, _ in converted:
            source.unlink()
        print(f"removed {len(converted)} source HTML file(s)")
    else:
        print(f"kept {len(converted)} source HTML file(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
