import gzip
import pathlib
import re
import sys
import xml.etree.ElementTree as ET

_NS = {"t": "http://www.tei-c.org/ns/1.0"}
_ACUTE = "\u0301"
_POS_NORM = {
    "n": "n",
    "noun": "n",
    "v": "v",
    "verb": "v",
    "adj": "adj",
    "adv": "adv",
    "prep": "prep",
    "conj": "conj",
    "pron": "pron",
    "interj": "int",
    "num": "num",
    "art": "art",
    "part": "part",
    "phrase": "phr",
}
_SPACE_RE = re.compile(r"\s+")
_CYRILLIC_RE = re.compile(r"[А-Яа-яЁё]")
_BAD_CHARS_RE = re.compile(r"[\t\r\n;|]")


def _clean_gloss(raw: str) -> str:
    cleaned = raw.replace(_ACUTE, "").strip()
    cleaned = _BAD_CHARS_RE.sub(" ", cleaned)
    cleaned = _SPACE_RE.sub(" ", cleaned).strip(" ,.;:-")
    if not cleaned or len(cleaned) > 64:
        return ""
    if not _CYRILLIC_RE.search(cleaned):
        return ""
    return cleaned


def _clean_ipa(raw: str) -> str:
    cleaned = _SPACE_RE.sub(" ", raw.replace("\t", " ").strip())
    if not cleaned or len(cleaned) > 48:
        return ""
    return cleaned


def build_dictionary(tei_path: pathlib.Path, out_path: pathlib.Path) -> tuple[int, int]:
    entries: dict[str, tuple[str, dict[str, list[list[str]]]]] = {}

    for _, elem in ET.iterparse(tei_path, events=("end",)):
        if elem.tag != "{http://www.tei-c.org/ns/1.0}entry":
            continue
        orth_el = elem.find("./t:form/t:orth", _NS)
        if orth_el is not None and orth_el.text:
            word = _SPACE_RE.sub(" ", orth_el.text.strip().lower())
            if word and len(word) <= 80 and "\t" not in word:
                pos_el = elem.find("./t:gramGrp/t:pos", _NS)
                raw_pos = pos_el.text.strip().lower() if pos_el is not None and pos_el.text else ""
                pos = _POS_NORM.get(raw_pos, "")
                ipa = ""
                for pron_el in elem.findall("./t:form/t:pron", _NS):
                    if pron_el.text and pron_el.text.strip().startswith("/"):
                        ipa = _clean_ipa(pron_el.text)
                        if ipa:
                            break
                if not ipa:
                    ipa_el = elem.find("./t:form/t:pron", _NS)
                    if ipa_el is not None and ipa_el.text:
                        ipa = _clean_ipa(ipa_el.text)

                sense_groups: list[list[str]] = []
                for sense_el in elem.findall("./t:sense", _NS):
                    group: list[str] = []
                    seen_local: set[str] = set()
                    for q in sense_el.findall('./t:cit[@type="trans"]/t:quote', _NS):
                        if q.text:
                            gloss = _clean_gloss(q.text)
                            if gloss and gloss.lower() not in seen_local:
                                seen_local.add(gloss.lower())
                                group.append(gloss)
                    if group:
                        sense_groups.append(group)

                if sense_groups:
                    existing = entries.get(word)
                    if existing is None:
                        entries[word] = (ipa, {pos: sense_groups})
                    else:
                        cur_ipa, pos_map = existing
                        if not cur_ipa and ipa:
                            cur_ipa = ipa
                        pos_map.setdefault(pos, []).extend(sense_groups)
                        entries[word] = (cur_ipa, pos_map)
        elem.clear()

    lines: list[str] = []
    for word in sorted(entries):
        ipa, pos_map = entries[word]
        ordered_pos = sorted(
            pos_map.items(),
            key=lambda kv: (-len(kv[1]), kv[0]),
        )
        selected_by_pos: dict[str, list[str]] = {}
        seen_all: set[str] = set()

        def _pick_round(max_total: int) -> None:
            max_depth = max((len(g) for _, groups in ordered_pos for g in groups), default=0)
            max_senses = max((len(groups) for _, groups in ordered_pos), default=0)
            for sense_idx in range(max_senses):
                for pos, groups in ordered_pos:
                    if len(seen_all) >= max_total:
                        return
                    if sense_idx >= len(groups):
                        continue
                    for cand in groups[sense_idx]:
                        key = cand.lower()
                        if key not in seen_all:
                            seen_all.add(key)
                            selected_by_pos.setdefault(pos, []).append(cand)
                            break
            for depth in range(1, max_depth):
                for pos, groups in ordered_pos:
                    for group in groups:
                        if len(seen_all) >= max_total:
                            return
                        if depth >= len(group):
                            continue
                        cand = group[depth]
                        key = cand.lower()
                        if key not in seen_all:
                            seen_all.add(key)
                            selected_by_pos.setdefault(pos, []).append(cand)

        _pick_round(6)
        parts: list[str] = []
        for pos, _ in ordered_pos:
            glosses = selected_by_pos.get(pos)
            if glosses:
                joined = "|".join(glosses)
                parts.append(f"{pos}:{joined}" if pos else joined)
        if parts:
            lines.append(f"{word}\t{ipa}\t{';'.join(parts)}")

    out_path.parent.mkdir(parents=True, exist_ok=True)
    raw = "\n".join(lines).encode("utf-8")
    compressed = gzip.compress(raw, compresslevel=9, mtime=0)
    out_path.write_bytes(compressed)
    return len(lines), len(compressed)


if __name__ == "__main__":
    tei_src = pathlib.Path(sys.argv[1])
    dest_gz = pathlib.Path(sys.argv[2])
    word_count, size_bytes = build_dictionary(tei_src, dest_gz)
    print(f"words={word_count} gz_bytes={size_bytes} ({size_bytes / 1_000_000:.2f} MB)")
