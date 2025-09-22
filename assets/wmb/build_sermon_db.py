import os
import sqlite3

# -------- CONFIG --------
SERMONS_FOLDER = "../wmb"  # Folder containing your .txt files
DB_NAME = "sermons.db"          # Output database file
# ------------------------

def create_database():
    """Creates SQLite FTS5 database."""
    conn = sqlite3.connect(DB_NAME)
    cur = conn.cursor()

    # Drop old table if exists
    cur.execute("DROP TABLE IF EXISTS sermons")

    # Create FTS5 table for full-text search
    cur.execute("""
        CREATE VIRTUAL TABLE sermons USING fts5(
            title,
            year,
            location,
            full_text
        )
    """)
    conn.commit()
    conn.close()

def insert_sermon(title, year, location, full_text):
    """Inserts a sermon into the database."""
    conn = sqlite3.connect(DB_NAME)
    cur = conn.cursor()
    cur.execute(
        "INSERT INTO sermons (title, year, location, full_text) VALUES (?, ?, ?, ?)",
        (title, year, location, full_text)
    )
    conn.commit()
    conn.close()

def process_txt_files():
    """Reads all .txt sermons and inserts into DB."""
    for filename in os.listdir(SERMONS_FOLDER):
        if filename.endswith(".txt"):
            filepath = os.path.join(SERMONS_FOLDER, filename)

            with open(filepath, "r", encoding="utf-8") as f:
                lines = f.readlines()

                if len(lines) < 5:  # 3 metadata + 1 empty line + sermon
                    print(f"Skipping {filename} (not enough lines)")
                    continue

                title = lines[0].strip()
                year = lines[1].strip()
                location = lines[2].strip()

                # Skip the blank line after location
                sermon_start_index = 4 if lines[3].strip() == "" else 3
                full_text = "".join(lines[sermon_start_index:]).strip()

                insert_sermon(title, year, location, full_text)
                print(f"Inserted: {title}")

if __name__ == "__main__":
    print("Creating database...")
    create_database()

    print("Processing .txt files...")
    process_txt_files()

    print(f"✅ Done! '{DB_NAME}' has been created.")
