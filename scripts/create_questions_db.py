#!/usr/bin/env python3
"""Create the bundled questions SQLite database from docs/questions.json.

This is a one-time development script. The generated assets/questions.db is
bundled in the APK and copied to the app's database directory on first launch.

Usage:
    python3 scripts/create_questions_db.py
"""

import json
import os
import sqlite3
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_DIR = os.path.dirname(SCRIPT_DIR)
QUESTIONS_JSON = os.path.join(PROJECT_DIR, "docs", "questions.json")
OUTPUT_DB = os.path.join(PROJECT_DIR, "assets", "questions.db")


def main():
    with open(QUESTIONS_JSON, "r", encoding="utf-8") as f:
        data = json.load(f)

    categories = data["categories"]
    questions = data["questions"]

    if os.path.exists(OUTPUT_DB):
        os.remove(OUTPUT_DB)

    os.makedirs(os.path.dirname(OUTPUT_DB), exist_ok=True)

    conn = sqlite3.connect(OUTPUT_DB)
    conn.execute("PRAGMA journal_mode=WAL")
    conn.execute("PRAGMA foreign_keys=ON")

    conn.executescript("""
        CREATE TABLE Category (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            shortName TEXT NOT NULL,
            description TEXT NOT NULL,
            questionCount INTEGER NOT NULL DEFAULT 0
        );

        CREATE TABLE Question (
            id INTEGER PRIMARY KEY,
            categoryId INTEGER NOT NULL,
            questionText TEXT NOT NULL,
            options TEXT NOT NULL,
            correctAnswer INTEGER NOT NULL,
            FOREIGN KEY (categoryId) REFERENCES Category(id)
        );

        CREATE INDEX idx_question_category ON Question(categoryId);
    """)

    for cat in categories:
        cat_questions = [q for q in questions if q["category_id"] == cat["id"]]
        conn.execute(
            "INSERT INTO Category (id, name, shortName, description, questionCount) VALUES (?, ?, ?, ?, ?)",
            (cat["id"], cat["name"], cat["short_name"], cat["description"], len(cat_questions)),
        )

    for q in questions:
        conn.execute(
            "INSERT INTO Question (id, categoryId, questionText, options, correctAnswer) VALUES (?, ?, ?, ?, ?)",
            (
                q["id"],
                q["category_id"],
                q["question_text"],
                json.dumps(q["options"], ensure_ascii=False),
                q["correct_answer"],
            ),
        )

    conn.commit()

    cat_count = conn.execute("SELECT COUNT(*) FROM Category").fetchone()[0]
    q_count = conn.execute("SELECT COUNT(*) FROM Question").fetchone()[0]
    conn.close()

    size_kb = os.path.getsize(OUTPUT_DB) / 1024
    print(f"Created {OUTPUT_DB}")
    print(f"  Categories: {cat_count}")
    print(f"  Questions:  {q_count}")
    print(f"  Size:       {size_kb:.1f} KB")


if __name__ == "__main__":
    main()
