#!/usr/bin/env python3
"""
CCSE PDF Question Extractor

Extracts ~300 questions from the CCSE 2026 manual PDF.
Handles two-column layout, multi-line questions, True/False options.
Uses word-level positioning for robust parsing.

Usage:
  python3 scripts/extract_questions.py                          # full extraction
  python3 scripts/extract_questions.py --limit 10              # test on 10
  python3 scripts/extract_questions.py --output custom.json
"""

import argparse
import json
import logging
import re
import sys
from collections import OrderedDict
from pathlib import Path

import pdfplumber

logging.basicConfig(level=logging.INFO, format="%(levelname)s | %(message)s")
log = logging.getLogger("extract")

PAGE_WIDTH_THRESHOLD = 220

CATEGORIES = OrderedDict([
    (1, {
        "id": 1,
        "name": "Gobierno, legislación y participación ciudadana",
        "short_name": "government",
        "description": "Poderes del Estado, Gobierno, instituciones, participación ciudadana",
    }),
    (2, {
        "id": 2,
        "name": "Derechos y deberes fundamentales",
        "short_name": "laws",
        "description": "Derechos, deberes y libertades de la Constitución española",
    }),
    (3, {
        "id": 3,
        "name": "Organización territorial de España. Geografía física y política",
        "short_name": "geography",
        "description": "Geografía física y política de España, organización territorial",
    }),
    (4, {
        "id": 4,
        "name": "Cultura e historia de España",
        "short_name": "culture",
        "description": "Cultura e historia de España",
    }),
    (5, {
        "id": 5,
        "name": "Sociedad española",
        "short_name": "society",
        "description": "Sociedad española, economía, transporte, educación",
    }),
])

OPTION_LETTERS = {"a": 0, "b": 1, "c": 2, "d": 3}


def category_from_question_num(qnum: int) -> int:
    return qnum // 1000


# ---------- Answer Key Parsing ----------

def parse_answer_key(pdf_path: str) -> dict[int, str]:
    """Parse answer key from solution pages (99-101)."""
    pdf = pdfplumber.open(pdf_path)
    answer_key = {}
    for page in pdf.pages:
        text = page.extract_text() or ""
        if not text:
            continue
        entries = re.findall(r"(\d{4})\s+([a-d])", text)
        if len(entries) > 15:
            for qnum_str, letter in entries:
                qnum = int(qnum_str)
                if 1000 <= qnum <= 5999:
                    answer_key[qnum] = letter
    pdf.close()
    log.info("Parsed %d answer keys from solutions", len(answer_key))
    return answer_key


# ---------- Word-Level Question Parsing ----------

def is_question_number(word: str) -> bool:
    """Check if a word is a 4-digit question number (1001-5999)."""
    if len(word) != 4:
        return False
    try:
        n = int(word)
        return 1001 <= n <= 5999
    except ValueError:
        return False


def is_option_marker(word: str) -> bool:
    """Check if a word is an option marker like a., b., c., d."""
    return bool(re.match(r"^[a-d]\.$", word.strip()))


def extract_questions_from_pdf(
    pdf_path: str,
    answer_key: dict[int, str],
    limit: int = 0,
    start_at: int = 0,
) -> list[dict]:
    """Extract questions using word-level column-aware processing."""
    pdf = pdfplumber.open(pdf_path)
    questions: dict[int, dict] = {}
    answer_key_set = set(answer_key.keys())

    for page_num in range(len(pdf.pages)):
        page = pdf.pages[page_num]
        words = page.extract_words(keep_blank_chars=True, x_tolerance=3)
        if not words:
            continue

        left_col = sorted(
            [w for w in words if w["x0"] < PAGE_WIDTH_THRESHOLD and w["text"].strip()],
            key=lambda w: (w["top"], w["x0"]),
        )
        right_col = sorted(
            [w for w in words if w["x0"] >= PAGE_WIDTH_THRESHOLD and w["text"].strip()],
            key=lambda w: (w["top"], w["x0"]),
        )

        for col_words in [left_col, right_col]:
            if not col_words:
                continue
            _process_column(col_words, questions, answer_key_set, limit, start_at)
            if limit and len(questions) >= limit:
                break
        if limit and len(questions) >= limit:
            break

    pdf.close()
    log.info("Extracted %d questions total", len(questions))
    return list(questions.values())


def _process_column(
    col_words: list[dict],
    questions: dict[int, dict],
    answer_key_set: set[int],
    limit: int,
    start_at: int,
):
    """Process a single column's words and extract questions."""
    i = 0
    while i < len(col_words):
        w = col_words[i]
        text = w["text"].strip()
        if not is_question_number(text):
            i += 1
            continue

        qnum = int(text)

        if qnum not in answer_key_set:
            i += 1
            continue
        if qnum in questions:
            i += 1
            continue
        if limit and len(questions) >= limit:
            return
        if start_at and qnum < start_at:
            i += 1
            continue

        i += 1

        question_word_parts = []
        option_words: dict[str, list[str]] = {}
        current_opt_letter: str | None = None

        while i < len(col_words):
            nw = col_words[i]
            ntext = nw["text"].strip()

            if is_question_number(ntext):
                break

            if is_option_marker(ntext):
                letter = ntext[0]
                current_opt_letter = letter
                option_words.setdefault(letter, [])
                if letter not in OPTION_LETTERS:
                    current_opt_letter = None
                i += 1
                continue

            if current_opt_letter:
                option_words.setdefault(current_opt_letter, [])
                option_words[current_opt_letter].append(ntext)
            else:
                question_word_parts.append(ntext)

            i += 1

        if not option_words:
            continue

        question_text = " ".join(question_word_parts).strip()
        question_text = re.sub(r"\s+", " ", question_text)

        options = []
        for letter in ["a", "b", "c", "d"]:
            if letter in option_words:
                opt_text = " ".join(option_words[letter]).strip().rstrip(".")
                options.append(opt_text)

        if len(options) < 2:
            continue

        questions[qnum] = {
            "id": qnum,
            "category_id": category_from_question_num(qnum),
            "question_text": question_text,
            "options": options,
        }


# ---------- Answer Matching ----------

def match_answers(questions: list[dict], answer_key: dict[int, str]) -> list[dict]:
    """Add correct_answer index using the answer key."""
    matched = []
    for q in questions:
        qnum = q["id"]
        letter = answer_key.get(qnum)
        if letter is None:
            continue
        idx = OPTION_LETTERS.get(letter, -1)
        if 0 <= idx < len(q["options"]):
            q["correct_answer"] = idx
            matched.append(q)
        else:
            log.warning("Q%d: answer '%s' out of range for %d options", qnum, letter, len(q["options"]))
    log.info("Matched %d questions with answers", len(matched))
    return matched


# ---------- Output ----------

def sort_questions(questions: list[dict]) -> list[dict]:
    return sorted(questions, key=lambda q: (q["category_id"], q["id"]))


def build_output(questions: list[dict]) -> dict:
    return {
        "meta": {
            "source": "manual-ccse-2026.pdf",
            "total_questions": len(questions),
            "categories": len(CATEGORIES),
        },
        "categories": list(CATEGORIES.values()),
        "questions": questions,
    }


# ---------- Validation ----------

def validate_output(output: dict) -> bool:
    questions = output["questions"]
    total = len(questions)
    log.info("=== VALIDATION ===")
    log.info("Total questions: %d", total)

    if total == 0:
        log.error("No questions extracted!")
        return False

    by_cat: dict[int, list] = {}
    for q in questions:
        by_cat.setdefault(q["category_id"], []).append(q)

    expected_counts = {1: 120, 2: 36, 3: 24, 4: 36, 5: 84}
    all_ok = True
    log.info("Per category:")
    for cid, cat in CATEGORIES.items():
        count = len(by_cat.get(cid, []))
        exp = expected_counts.get(cid, "?")
        status = "✓" if count == exp else f"MISMATCH (expected ~{exp})"
        log.info("  %s: %d %s", cat["short_name"], count, status)
        if count != exp:
            all_ok = False

    if total < 200:
        log.error("Only %d questions extracted (< 200). Blocking.", total)
        return False
    if total < 250:
        log.warning("Only %d questions extracted (< 250). Proceed with caution.", total)

    missing_answer = sum(1 for q in questions if q.get("correct_answer") is None)
    missing_options = sum(1 for q in questions if len(q.get("options", [])) < 2)
    if missing_answer:
        log.warning("%d questions missing correct answer", missing_answer)
        all_ok = False
    if missing_options:
        log.warning("%d questions have <2 options", missing_options)
        all_ok = False

    log.info("=== VALIDATION DONE ===")
    return all_ok


# ---------- CLI ----------

def main():
    parser = argparse.ArgumentParser(description="Extract CCSE questions from PDF to structured JSON")
    parser.add_argument("-i", "--input", default="docs/manual-ccse-2026.pdf", help="Path to the CCSE PDF")
    parser.add_argument("-o", "--output", default="docs/questions.json", help="Output JSON path")
    parser.add_argument("-n", "--limit", type=int, default=0, help="Limit to first N questions")
    parser.add_argument("--start-at", type=int, default=0, help="Start at question number (e.g. 4001)")
    parser.add_argument("--skip-validation", action="store_true", help="Skip validation")
    args = parser.parse_args()

    pdf_path = args.input
    if not Path(pdf_path).exists():
        log.error("PDF not found: %s", pdf_path)
        sys.exit(1)

    log.info("Step 1: Parsing answer key...")
    answer_key = parse_answer_key(pdf_path)
    if not answer_key:
        log.error("No answer keys found. Aborting.")
        sys.exit(1)
    log.info("  Found %d answer entries", len(answer_key))

    log.info("Step 2: Extracting questions...")
    questions = extract_questions_from_pdf(pdf_path, answer_key, limit=args.limit, start_at=args.start_at)
    log.info("  Extracted %d raw questions", len(questions))

    log.info("Step 3: Matching with answer key...")
    questions = match_answers(questions, answer_key)
    questions = sort_questions(questions)

    output = build_output(questions)

    if not args.skip_validation:
        valid = validate_output(output)
        if not valid:
            log.warning("Validation flagged issues — review output carefully.")

    output_path = args.output
    with open(output_path, "w", encoding="utf-8") as f:
        json.dump(output, f, ensure_ascii=False, indent=2)
    log.info("Written to %s", output_path)


if __name__ == "__main__":
    main()
