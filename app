
import os
import sqlite3
from functools import wraps

from flask import (
    Flask,
    abort,
    g,
    jsonify,
    redirect,
    request,
    send_from_directory,
    session,
    render_template,
    url_for
)

from werkzeug.security import (
    check_password_hash,
    generate_password_hash
)


# --------------------------------------------------
# APPLICATION CONFIGURATION
# --------------------------------------------------

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.path.join(BASE_DIR, "padhai.db")

app = Flask(
    __name__,
    template_folder="templates",
    static_folder="static"
)

app.secret_key = os.environ.get(
    "SECRET_KEY",
    "change-me-before-deploying"
)

# Session configuration
app.config["SESSION_PERMANENT"] = False
app.config["PERMANENT_SESSION_LIFETIME"] = 60 * 60 * 24 * 30


# --------------------------------------------------
# DATABASE SCHEMA
# --------------------------------------------------

SCHEMA = """
CREATE TABLE IF NOT EXISTS users (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    name          TEXT NOT NULL,
    email         TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    interests     TEXT,
    topics        TEXT,
    created_at    TEXT DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS questions (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id    INTEGER NOT NULL REFERENCES users(id),
    title      TEXT NOT NULL,
    topic      TEXT NOT NULL,
    details    TEXT,
    level      TEXT,
    created_at TEXT DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS answers (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    question_id INTEGER NOT NULL REFERENCES questions(id),
    user_id     INTEGER NOT NULL REFERENCES users(id),
    body        TEXT NOT NULL,
    is_helpful  INTEGER DEFAULT 0,
    created_at  TEXT DEFAULT CURRENT_TIMESTAMP
);
"""


# --------------------------------------------------
# DATABASE CONNECTION
# --------------------------------------------------

def get_db():
    if "db" not in g:
        g.db = sqlite3.connect(DB_PATH)
        g.db.row_factory = sqlite3.Row

        # Enable foreign key constraints
        g.db.execute("PRAGMA foreign_keys = ON")

    return g.db


@app.teardown_appcontext
def close_db(exc):
    db = g.pop("db", None)

    if db is not None:
        db.close()


def init_db():
    with sqlite3.connect(DB_PATH) as conn:
        conn.execute("PRAGMA foreign_keys = ON")
        conn.executescript(SCHEMA)


# --------------------------------------------------
# AUTHENTICATION DECORATOR
# --------------------------------------------------

def login_required(view):
    @wraps(view)
    def wrapped(*args, **kwargs):

        if "user_id" not in session:
            return redirect(url_for("login_page"))

        return view(*args, **kwargs)

    return wrapped


# --------------------------------------------------
# HOME PAGE
# --------------------------------------------------

@app.route("/")
def home():
    return render_template("index.html")


# --------------------------------------------------
# LOGIN PAGE
# --------------------------------------------------

@app.route("/login.html")
def login_page():

    if "user_id" in session:
        return redirect(url_for("ask_page"))

    return render_template("login.html")


# --------------------------------------------------
# LOGIN SUBMISSION
# --------------------------------------------------

@app.route("/login-submit.html", methods=["POST"])
def login_submit():

    email = request.form.get("email", "").strip().lower()
    password = request.form.get("password", "")

    if not email or not password:
        abort(400, "Email and password are required.")

    user = get_db().execute(
        "SELECT * FROM users WHERE email = ?",
        (email,)
    ).fetchone()

    if user is None or not check_password_hash(
        user["password_hash"], password
    ):
        abort(401, "Wrong email or password.")

    # Clear any previous session data
    session.clear()

    # Store logged-in user
    session["user_id"] = user["id"]

    # Remember login preference
    session.permanent = bool(request.form.get("remember"))

    return redirect(url_for("ask_page"))


# --------------------------------------------------
# SIGNUP PAGE
# --------------------------------------------------

@app.route("/signup.html")
def signup_page():

    if "user_id" in session:
        return redirect(url_for("ask_page"))

    return render_template("signup.html")


# --------------------------------------------------
# SIGNUP SUBMISSION
# --------------------------------------------------

@app.route("/signup-submit.html", methods=["POST"])
def signup_submit():

    name = request.form.get("name", "").strip()
    email = request.form.get("email", "").strip().lower()
    password = request.form.get("password", "")
    confirm = request.form.get("confirm_password", "")

    interests = ",".join(
        request.form.getlist("interests")
    )

    topics = request.form.get("topics", "").strip()

    # Validate fields
    if not name or not email or len(password) < 8:
        abort(400, "Missing or invalid fields.")

    if password != confirm:
        abort(400, "Passwords do not match.")

    if not request.form.get("agree"):
        abort(400, "You must agree to the guidelines.")

    db = get_db()

    try:

        cur = db.execute(
            """
            INSERT INTO users
            (name, email, password_hash, interests, topics)
            VALUES (?, ?, ?, ?, ?)
            """,
            (
                name,
                email,
                generate_password_hash(password),
                interests,
                topics
            )
        )

        db.commit()

    except sqlite3.IntegrityError:
        abort(400, "That email is already registered.")

    # Automatically log in after signup
    session.clear()
    session["user_id"] = cur.lastrowid

    return redirect(url_for("ask_page"))


# --------------------------------------------------
# LOGOUT
# --------------------------------------------------

@app.route("/logout.html")
def logout():

    session.clear()

    return redirect(url_for("home"))


# --------------------------------------------------
# ASK QUESTION PAGE
# --------------------------------------------------

@app.route("/ask.html")
@login_required
def ask_page():

    return render_template("ask.html")


# --------------------------------------------------
# SUBMIT QUESTION
# --------------------------------------------------

@app.route("/submit-question.html", methods=["POST"])
@login_required
def submit_question():

    title = request.form.get("title", "").strip()
    topic = request.form.get("topic", "").strip()
    details = request.form.get("details", "").strip()
    level = request.form.get("level", "")

    if not title or not topic:
        abort(400, "Title and topic are required.")

    db = get_db()

    cur = db.execute(
        """
        INSERT INTO questions
        (user_id, title, topic, details, level)
        VALUES (?, ?, ?, ?, ?)
        """,
        (
            session["user_id"],
            title,
            topic,
            details,
            level
        )
    )

    db.commit()

    return redirect(
        url_for("any_page", filename="question")
        + f"?id={cur.lastrowid}"
    )


# --------------------------------------------------
# QUESTIONS API
# --------------------------------------------------

@app.route("/api/questions")
def api_questions():

    rows = get_db().execute(
        """
        SELECT
            q.id,
            q.title,
            q.topic,
            q.created_at,
            u.name AS author,
            (
                SELECT COUNT(*)
                FROM answers a
                WHERE a.question_id = q.id
            ) AS answer_count
        FROM questions q
        JOIN users u ON u.id = q.user_id
        ORDER BY q.created_at DESC
        LIMIT 20
        """
    ).fetchall()

    return jsonify([dict(row) for row in rows])


# --------------------------------------------------
# SINGLE QUESTION API
# --------------------------------------------------

@app.route("/api/questions/<int:qid>")
def api_question(qid):

    db = get_db()

    question = db.execute(
        """
        SELECT
            q.*,
            u.name AS author
        FROM questions q
        JOIN users u ON u.id = q.user_id
        WHERE q.id = ?
        """,
        (qid,)
    ).fetchone()

    if question is None:
        abort(404)

    answers = db.execute(
        """
        SELECT
            a.*,
            u.name AS author
        FROM answers a
        JOIN users u ON u.id = a.user_id
        WHERE a.question_id = ?
        ORDER BY a.created_at
        """,
        (qid,)
    ).fetchall()

    return jsonify({
        "question": dict(question),
        "answers": [dict(answer) for answer in answers]
    })


# --------------------------------------------------
# POST ANSWER API
# --------------------------------------------------

@app.route("/api/questions/<int:qid>/answers", methods=["POST"])
@login_required
def post_answer(qid):

    data = request.get_json()
    body = data.get("body", "").strip() if data else ""

    if not body:
        abort(400, "Answer body is required.")

    db = get_db()

    question = db.execute(
        "SELECT id FROM questions WHERE id = ?",
        (qid,)
    ).fetchone()

    if question is None:
        abort(404)

    cur = db.execute(
        """
        INSERT INTO answers (question_id, user_id, body)
        VALUES (?, ?, ?)
        """,
        (qid, session["user_id"], body)
    )

    db.commit()

    return jsonify({"id": cur.lastrowid}), 201


# --------------------------------------------------
# CURRENT USER API
# --------------------------------------------------

@app.route("/api/me")
def api_me():

    if "user_id" not in session:
        return jsonify({"logged_in": False})

    user = get_db().execute(
        """
        SELECT id, name
        FROM users
        WHERE id = ?
        """,
        (session["user_id"],)
    ).fetchone()

    if user is None:
        session.clear()
        return jsonify({"logged_in": False})

    return jsonify({
        "logged_in": True,
        "user": dict(user)
    })


# --------------------------------------------------
# USER PROFILE API
# --------------------------------------------------

@app.route("/api/profile")
@login_required
def api_profile():

    db = get_db()
    user_id = session["user_id"]

    user = db.execute(
        """
        SELECT id, name, email, created_at
        FROM users
        WHERE id = ?
        """,
        (user_id,)
    ).fetchone()

    if user is None:
        abort(404)

    # Count questions asked
    questions_asked = db.execute(
        "SELECT COUNT(*) as count FROM questions WHERE user_id = ?",
        (user_id,)
    ).fetchone()["count"]

    # Count answers given
    answers_given = db.execute(
        "SELECT COUNT(*) as count FROM answers WHERE user_id = ?",
        (user_id,)
    ).fetchone()["count"]

    return jsonify({
        "user": dict(user),
        "questions_asked": questions_asked,
        "answers_given": answers_given
    })


# --------------------------------------------------
# MY QUESTIONS API
# --------------------------------------------------

@app.route("/api/my-questions")
@login_required
def api_my_questions():

    rows = get_db().execute(
        """
        SELECT id, title, topic, created_at,
               (
                   SELECT COUNT(*)
                   FROM answers a
                   WHERE a.question_id = q.id
               ) AS answer_count
        FROM questions q
        WHERE q.user_id = ?
        ORDER BY q.created_at DESC
        """,
        (session["user_id"],)
    ).fetchall()

    return jsonify([dict(row) for row in rows])


# --------------------------------------------------
# MY ANSWERS API
# --------------------------------------------------

@app.route("/api/my-answers")
@login_required
def api_my_answers():

    rows = get_db().execute(
        """
        SELECT a.id, a.body, a.created_at,
               q.id as question_id, q.title as question_title
        FROM answers a
        JOIN questions q ON q.id = a.question_id
        WHERE a.user_id = ?
        ORDER BY a.created_at DESC
        """,
        (session["user_id"],)
    ).fetchall()

    return jsonify([dict(row) for row in rows])


# --------------------------------------------------
# DYNAMIC HTML PAGES
# --------------------------------------------------

@app.route("/<path:filename>.html")
def any_page(filename):

    # Prevent accessing pages that do not exist
    template_path = os.path.join(
        app.template_folder,
        f"{filename}.html"
    )

    if not os.path.isfile(template_path):
        abort(404)

    return render_template(f"{filename}.html")


# --------------------------------------------------
# APPLICATION START
# --------------------------------------------------

if __name__ == "__main__":

    init_db()

    app.run(
        debug=True
    )
