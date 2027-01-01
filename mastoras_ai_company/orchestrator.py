#!/usr/bin/env python3
"""
Help Home — Κύριος Agent Orchestrator (Mikey jr / mikey_jr)
Παρακολουθεί ΠΡΑΓΜΑΤΙΚΕΣ αλλαγές ανά τομέα (Έλενα, Νίκος, Σοφία, Βασίλης/Πέτρος)
σε σχέση με το προηγούμενο report (`reports/last_state.json`).
Όταν κάποιος agent δεν έχει αλλάξει τίποτα, γράφει καθαρά «Δεν άλλαξε τίποτα.»
αντί να επαναλαμβάνει παλιές αλλαγές.
"""

import argparse
import datetime as dt
import hashlib
import html
import json
import os
import re
import smtplib
import time
import urllib.request
from email.message import EmailMessage
from pathlib import Path
from zoneinfo import ZoneInfo

BASE_DIR = Path(__file__).resolve().parent
CONFIG_PATH = BASE_DIR / "agents_config.json"
ALL_QUESTIONS_PATH = BASE_DIR / "all_questions.json"
UNKNOWN_QUEUE_PATH = BASE_DIR / "unknown_queue.json"
APP_DIR = Path(os.environ.get("APP_DIR", "/home/antigravity/mastoras_3d"))
REPORTS_DIR = BASE_DIR / "reports"
LOGS_DIR = BASE_DIR / "logs"
LAST_STATE_PATH = REPORTS_DIR / "last_state.json"

ATHENS_TZ = ZoneInfo("Europe/Athens")
NO_CHANGE_TEXT = "Δεν άλλαξε τίποτα."


def load_json_list(path: Path) -> list:
    if not path.exists():
        return []
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        return data if isinstance(data, list) else []
    except Exception:
        return []


def fetch_sheet_questions(url: str) -> tuple[list, str]:
    clean = (url or "").strip()
    if not clean:
        return [], "not_configured"
    try:
        req = urllib.request.Request(clean, headers={"User-Agent": "HelpHome-MikeyJr/1.0"})
        with urllib.request.urlopen(req, timeout=12) as resp:
            raw = resp.read().decode("utf-8")
        data = json.loads(raw)
        if isinstance(data, list):
            return data, f"ok ({len(data)} rows)"
        return [], "invalid_format"
    except Exception as exc:
        return [], f"error ({exc})"


def load_json_dict(path: Path) -> dict | None:
    if not path.exists():
        return None
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        return data if isinstance(data, dict) else None
    except Exception:
        return None


def load_config() -> dict:
    with CONFIG_PATH.open("r", encoding="utf-8") as f:
        return json.load(f)


def normalize_greek(text: str) -> str:
    rep = {
        "ά": "α", "έ": "ε", "ή": "η", "ί": "ι", "ΐ": "ι", "ϊ": "ι",
        "ό": "ο", "ύ": "υ", "ΰ": "υ", "ϋ": "υ", "ώ": "ω", "ς": "σ",
    }
    return "".join(rep.get(c, c) for c in text.lower().strip())


def file_sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def hash_paths(base: Path, paths: list[Path]) -> dict[str, str]:
    result: dict[str, str] = {}
    for p in sorted(set(paths)):
        if p.is_file():
            rel = str(p.relative_to(base))
            result[rel] = file_sha256(p)
    return result


def diff_file_hashes(prev: dict[str, str], curr: dict[str, str]) -> tuple[list[str], list[str], list[str]]:
    added = sorted(k for k in curr if k not in prev)
    removed = sorted(k for k in prev if k not in curr)
    modified = sorted(k for k in curr if k in prev and curr[k] != prev[k])
    return added, modified, removed


def format_short_names(paths: list[str], limit: int = 5) -> str:
    names = [Path(p).name for p in paths]
    if len(names) <= limit:
        return ", ".join(names)
    return f"{', '.join(names[:limit])} (+{len(names) - limit} ακόμα)"


def analyze_and_solve_question(item: dict) -> dict:
    raw = str(item.get("text") or item.get("userQuery") or "").strip()
    norm = normalize_greek(raw)

    high_risk_words = [
        "αερι", "υγραερι", "γκαζ", "καπν", "φωτι", "φλογ",
        "σπινθηρ", "ρευμα", "ηλεκτροπληξ", "φρεν", "στεγ",
    ]
    if any(w in norm for w in high_risk_words):
        risk = "high"
        solution = "ΚΟΚΚΙΝΗ ΠΡΟΕΙΔΟΠΟΙΗΣΗ: Καμία επισκευή μόνος σου. Απομάκρυνση, κλήση 112 / 199 / 166 και αδειούχος τεχνικός."
        category = "Ασφάλεια / Επείγον"
    elif any(w in norm for w in ["χιον", "αλυσιδ", "αυτοκινητ", "αμαξ", "λαστιχ", "μπαταρι", "μοπυ"]):
        risk = "medium"
        solution = "Οδηγίες ασφαλούς στάσης (αλάρμ, γιλέκο, τρίγωνο, ποτέ κάτω από το αμάξι) και τοποθέτηση/έλεγχος στον κινητήριο άξονα."
        category = "Αυτοκίνητο"
    elif any(w in norm for w in ["πομολ", "μεντεσ", "πορτ", "ντουλαπ", "κλειδαρι"]):
        risk = "low"
        solution = "Έλεγχος & ήπιο σφίξιμο βιδών με κατσαβίδι, καθάρισμα/λίπανση. Αν έχει σπάσει ο πείρος, αντικατάσταση με ίδιο μέγεθος."
        category = "Πόρτες & Σπίτι"
    elif any(w in norm for w in ["καζανακ", "βρυσ", "σιφον", "νερο", "σταζ", "διαρρο", "θερμοσιφ"]):
        risk = "medium"
        solution = "Κλείσε πρώτα την παροχή νερού (και τον διακόπτη στον πίνακα αν αφορά θερμοσίφωνα), σκούπισε υγρά μακριά από πρίζες και έλεγξε τσιμούχα/σύνδεσμο."
        category = "Υδραυλικά"
    elif any(w in norm for w in ["πλυντηρ", "ψυγει", "φουρν", "κλιματιστ", "καλοριφερ"]):
        risk = "medium"
        solution = "Βγάλε τη συσκευή από την πρίζα (ή κλείσε θέρμανση/λέβητα) πριν από οποιονδήποτε καθαρισμό φίλτρου ή οπτικό έλεγχο."
        category = "Συσκευές / Κλιματισμός"
    else:
        risk = "medium"
        solution = "Καταγραφή ως νέο ιδιωτικό προσχέδιο — έλεγχος από Βασίλη (διάγνωση) και Σοφία (ασφάλεια) πριν προταθεί για public."
        category = "Νέα κατηγορία (προς έλεγχο)"

    was_unknown = bool(item.get("wasUnknown", False))
    action = (
        "Να γίνει νέος οδηγός (απαιτεί έγκριση public)"
        if was_unknown
        else "Καλύπτεται ήδη από υπάρχοντα οδηγό"
    )
    return {
        "key": norm,
        "text": raw,
        "category": category,
        "risk": risk,
        "wasUnknown": was_unknown,
        "action": action,
        "proposedSolution": solution,
    }


def inspect_catalog(app_dir: Path) -> dict:
    catalog_path = app_dir / "lib" / "data" / "repair_catalog.dart"
    if not catalog_path.exists():
        return {"ok": False, "error": f"Δεν βρέθηκε το {catalog_path}"}

    text = catalog_path.read_text(encoding="utf-8")
    categories = len(re.findall(r"RepairCategory\(", text))
    issues = len(re.findall(r"RepairIssue\(", text))
    faults = len(re.findall(r"DiagnosisFault\(", text))
    uncertain_faults = len(re.findall(r"isUncertain:\s*true", text))
    high_risk_faults = len(re.findall(r"isHighRisk:\s*true", text))
    safety_notes = len(re.findall(r"safetyNote:", text))

    return {
        "ok": True,
        "categories": categories,
        "issues": issues,
        "faults": faults,
        "uncertain_faults": uncertain_faults,
        "high_risk_faults": high_risk_faults,
        "safety_notes": safety_notes,
        "all_faults_have_safety_notes": safety_notes >= faults,
    }


def inspect_builds(app_dir: Path) -> dict:
    web_index_local = app_dir / "build" / "web" / "index.html"
    web_index_docs = app_dir.parent / "docs" / "index.html"
    dart_files = list((app_dir / "lib").rglob("*.dart")) if (app_dir / "lib").exists() else []
    test_files = list((app_dir / "test").rglob("*.dart")) if (app_dir / "test").exists() else []
    return {
        "dart_files": len(dart_files),
        "test_files": len(test_files),
        "web_build_ready": web_index_local.exists() or web_index_docs.exists(),
    }


def collect_snapshot(app_dir: Path, catalog: dict, builds: dict, analyzed: list[dict]) -> dict:
    elena_files: list[Path] = []
    for p in [
        app_dir / "lib" / "main.dart",
        app_dir / "lib" / "widgets" / "viewer_3d_widget.dart",
        app_dir / "web" / "index.html",
        app_dir / "web" / "manifest.json",
        app_dir / "web" / "favicon.png",
    ]:
        if p.is_file():
            elena_files.append(p)
    for d in [app_dir / "lib" / "screens", app_dir / "assets" / "images", app_dir / "web" / "icons"]:
        if d.is_dir():
            elena_files.extend(p for p in d.rglob("*") if p.is_file())

    nikos_files: list[Path] = []
    for p in [app_dir / "pubspec.yaml"]:
        if p.is_file():
            nikos_files.append(p)
    for d in [app_dir / "lib" / "services", app_dir / "lib" / "state", app_dir / "lib" / "models", app_dir / "test"]:
        if d.is_dir():
            nikos_files.extend(p for p in d.rglob("*") if p.is_file())
    if (app_dir.parent / "docs" / "index.html").is_file():
        nikos_files.append(app_dir.parent / "docs" / "index.html")

    sofia_files = [
        p
        for p in [
            app_dir / "lib" / "data" / "repair_catalog.dart",
            app_dir / "lib" / "services" / "realtime_3d_generator.dart",
            app_dir / "lib" / "services" / "diagnosis_matcher.dart",
        ]
        if p.is_file()
    ]

    # Use repo root if docs/ is next to app_dir, otherwise app_dir
    hash_base = app_dir.parent if (app_dir.parent / "docs").is_dir() else app_dir

    return {
        "elena_files": hash_paths(hash_base, elena_files),
        "nikos_files": hash_paths(hash_base, nikos_files),
        "nikos_meta": {
            "dart_files": builds.get("dart_files", 0),
            "test_files": builds.get("test_files", 0),
            "web_build_ready": builds.get("web_build_ready", False),
        },
        "sofia_files": hash_paths(hash_base, sofia_files),
        "sofia_meta": {
            "faults": catalog.get("faults", 0),
            "uncertain_faults": catalog.get("uncertain_faults", 0),
            "high_risk_faults": catalog.get("high_risk_faults", 0),
            "safety_notes": catalog.get("safety_notes", 0),
            "all_faults_have_safety_notes": catalog.get("all_faults_have_safety_notes", False),
        },
        "question_keys": sorted(a["key"] for a in analyzed),
    }


def summarize_file_changes(added: list[str], modified: list[str], removed: list[str], label: str) -> str:
    parts = []
    if added:
        verb = "προστέθηκε" if len(added) == 1 else "προστέθηκαν"
        parts.append(f"{verb} {len(added)} ({format_short_names(added)})")
    if modified:
        verb = "ενημερώθηκε" if len(modified) == 1 else "ενημερώθηκαν"
        parts.append(f"{verb} {len(modified)} ({format_short_names(modified)})")
    if removed:
        verb = "αφαιρέθηκε" if len(removed) == 1 else "αφαιρέθηκαν"
        parts.append(f"{verb} {len(removed)} ({format_short_names(removed)})")
    return f"{label}: " + " · ".join(parts) + "."


def build_decisions(
    prev_state: dict | None,
    curr_state: dict,
    catalog: dict,
    builds: dict,
    analyzed: list[dict],
) -> tuple[list[dict], list[dict], bool]:
    """Returns (decisions, new_questions, any_change)."""
    if prev_state is None:
        # Very first run ever (no baseline saved yet)
        new_questions = analyzed
        decisions = [
            {
                "manager": "Έλενα (Προϊόν & Εικόνα)",
                "decision": f"Πρώτη καταγραφή κατάστασης ({len(curr_state['elena_files'])} αρχεία εμφάνισης).",
                "status": "baseline",
                "changed": True,
            },
            {
                "manager": "Νίκος (Εφαρμογή & Τεχνικά)",
                "decision": (
                    f"Πρώτη καταγραφή ({builds['dart_files']} αρχεία εφαρμογής, "
                    f"web: {'ΕΤΟΙΜΗ' if builds['web_build_ready'] else 'ΧΡΕΙΑΖΕΤΑΙ REBUILD'})."
                ),
                "status": "baseline",
                "changed": True,
            },
            {
                "manager": "Σοφία (Ασφάλεια)",
                "decision": (
                    f"Πρώτη καταγραφή ({catalog.get('faults', 0)} διαγνώσεις, "
                    f"{catalog.get('uncertain_faults', 0)} προσοχής, "
                    f"{catalog.get('high_risk_faults', 0)} υψηλού κινδύνου)."
                ),
                "status": "pass" if catalog.get("all_faults_have_safety_notes") else "attention_needed",
                "changed": True,
            },
            {
                "manager": "Βασίλης / Πέτρος (Ερωτήσεις χρηστών)",
                "decision": f"Πρώτη καταγραφή ({len(analyzed)} ερωτήσεις χρηστών).",
                "status": "awaiting_public_approval" if any(a["wasUnknown"] for a in analyzed) else "baseline",
                "changed": bool(analyzed),
            },
        ]
        return decisions, new_questions, True

    # 1. Έλενα
    e_add, e_mod, e_rem = diff_file_hashes(prev_state.get("elena_files", {}), curr_state["elena_files"])
    e_changed = bool(e_add or e_mod or e_rem)
    e_text = (
        summarize_file_changes(e_add, e_mod, e_rem, "Αλλαγές στην εμφάνιση")
        if e_changed
        else NO_CHANGE_TEXT
    )

    # 2. Νίκος
    n_add, n_mod, n_rem = diff_file_hashes(prev_state.get("nikos_files", {}), curr_state["nikos_files"])
    n_meta_changed = prev_state.get("nikos_meta") != curr_state["nikos_meta"]
    n_changed = bool(n_add or n_mod or n_rem or n_meta_changed)
    if n_changed:
        if n_add or n_mod or n_rem:
            n_text = summarize_file_changes(n_add, n_mod, n_rem, "Αλλαγές στην εφαρμογή")
        else:
            n_text = "Ενημερώθηκε η κατάσταση της έκδοσης."
        if prev_state.get("nikos_meta", {}).get("web_build_ready") != curr_state["nikos_meta"]["web_build_ready"]:
            n_text += f" Έκδοση web: {'ΕΤΟΙΜΗ' if builds['web_build_ready'] else 'ΧΡΕΙΑΖΕΤΑΙ REBUILD'}."
    else:
        n_text = NO_CHANGE_TEXT

    # 3. Σοφία
    s_add, s_mod, s_rem = diff_file_hashes(prev_state.get("sofia_files", {}), curr_state["sofia_files"])
    s_meta_changed = prev_state.get("sofia_meta") != curr_state["sofia_meta"]
    s_changed = bool(s_add or s_mod or s_rem or s_meta_changed)
    if s_changed:
        prev_faults = prev_state.get("sofia_meta", {}).get("faults", 0)
        curr_faults = curr_state["sofia_meta"]["faults"]
        diff_faults = curr_faults - prev_faults
        if diff_faults > 0:
            fault_note = f"+{diff_faults} νέες διαγνώσεις (σύνολο {curr_faults})"
        elif diff_faults < 0:
            fault_note = f"{diff_faults} διαγνώσεις (σύνολο {curr_faults})"
        else:
            fault_note = f"ενημερώθηκαν οδηγίες ασφαλείας ({curr_faults} διαγνώσεις)"
        safety_ok = "όλες έχουν σημείωση ασφαλείας" if catalog.get("all_faults_have_safety_notes") else "ΠΡΟΣΟΧΗ: λείπουν σημειώσεις ασφαλείας"
        s_text = f"Νέος έλεγχος: {fault_note}, {safety_ok}."
    else:
        s_text = NO_CHANGE_TEXT

    # 4. Βασίλης / Πέτρος
    prev_q_keys = set(prev_state.get("question_keys", []))
    new_questions = [a for a in analyzed if a["key"] not in prev_q_keys]
    q_changed = bool(new_questions)
    if q_changed:
        new_unknown = sum(1 for a in new_questions if a["wasUnknown"])
        q_label = "1 νέα ερώτηση" if len(new_questions) == 1 else f"{len(new_questions)} νέες ερωτήσεις"
        u_label = "1 νέο θέμα" if new_unknown == 1 else f"{new_unknown} νέα θέματα"
        q_text = f"{q_label} ({u_label} προς έγκριση public)."
    else:
        q_text = NO_CHANGE_TEXT

    decisions = [
        {
            "manager": "Έλενα (Προϊόν & Εικόνα)",
            "decision": e_text,
            "status": "private_ready" if e_changed else "no_change",
            "changed": e_changed,
        },
        {
            "manager": "Νίκος (Εφαρμογή & Τεχνικά)",
            "decision": n_text,
            "status": "private_ready" if n_changed else "no_change",
            "changed": n_changed,
        },
        {
            "manager": "Σοφία (Ασφάλεια)",
            "decision": s_text,
            "status": ("pass" if catalog.get("all_faults_have_safety_notes") else "attention_needed")
            if s_changed
            else "no_change",
            "changed": s_changed,
        },
        {
            "manager": "Βασίλης / Πέτρος (Ερωτήσεις χρηστών)",
            "decision": q_text,
            "status": "awaiting_public_approval" if q_changed else "no_change",
            "changed": q_changed,
        },
    ]
    any_change = any(d["changed"] for d in decisions)
    return decisions, new_questions, any_change


def run_cycle(send_email: bool = False, reason: str = "afternoon_17_00", dry_run: bool = False) -> Path:
    now = dt.datetime.now(ATHENS_TZ)
    cfg = load_config()
    REPORTS_DIR.mkdir(parents=True, exist_ok=True)
    LOGS_DIR.mkdir(parents=True, exist_ok=True)

    catalog = inspect_catalog(APP_DIR)
    builds = inspect_builds(APP_DIR)

    # Combine all_questions.json + unknown_queue.json + live Google Sheet (if configured)
    sheet_url = os.environ.get("QUESTIONS_SHEET_URL", "")
    sheet_questions, sheet_status = fetch_sheet_questions(sheet_url)
    raw_questions = load_json_list(ALL_QUESTIONS_PATH) + load_json_list(UNKNOWN_QUEUE_PATH) + sheet_questions
    seen = set()
    analyzed = []
    for item in raw_questions:
        txt = str(item.get("text") or item.get("userQuery") or "").strip()
        if not txt:
            continue
        key = normalize_greek(txt)
        if key in seen:
            continue
        seen.add(key)
        analyzed.append(analyze_and_solve_question(item))

    prev_state = load_json_dict(LAST_STATE_PATH)
    curr_state = collect_snapshot(APP_DIR, catalog, builds, analyzed)
    decisions, new_questions, any_change = build_decisions(prev_state, curr_state, catalog, builds, analyzed)

    date_str = now.strftime("%Y-%m-%d")
    time_str = now.strftime("%H:%M")

    if reason == "private_fix":
        subject_prefix = "[Help Home] Άδεια για δημοσίευση (Private → Public)"
        greeting = "Καλησπέρα!"
    elif reason == "morning_09_00":
        subject_prefix = f"[Help Home] Πρωινό Report 09:00 — {date_str}"
        greeting = "Καλημέρα!"
    else:
        subject_prefix = f"[Help Home] Απογευματινό Report 17:00 — {date_str}"
        greeting = "Καλησπέρα!"

    if not any_change and reason != "private_fix":
        subject_prefix += " (χωρίς αλλαγές)"

    # Section 2: show ONLY new questions since last report
    if new_questions:
        q_text = "\n".join(
            f"- «{a['text']}» → [{a['category']} | Κίνδυνος: {a['risk']}] {a['proposedSolution']} ({a['action']})"
            for a in new_questions
        )
        q_html = "".join(
            f"<li style='margin-bottom:10px;'><strong>«{html.escape(a['text'])}»</strong><br/>"
            f"<span style='color:#475569;font-size:12.5px;'>Κατηγορία: {html.escape(a['category'])} · {html.escape(a['action'])}</span><br/>"
            f"<span style='font-size:13.5px;'><strong>Προτεινόμενη λύση:</strong> {html.escape(a['proposedSolution'])}</span></li>"
            for a in new_questions
        )
    else:
        q_text = "- Δεν υπήρξαν νέες ερωτήσεις από την προηγούμενη ενημέρωση."
        q_html = "<li style='color:#475569;'>Δεν υπήρξαν νέες ερωτήσεις από την προηγούμενη ενημέρωση.</li>"

    if any_change:
        subtitle_plain = "Υπάρχουν νέες αλλαγές (έγιναν ιδιωτικά / private)."
        subtitle_html = f"{greeting} · {date_str} ({time_str} ώρα Ελλάδας) · Υπάρχουν νέες αλλαγές (<strong>ιδιωτικά / private</strong>)"
        banner_html = (
            "<div style='background:#fff7ed;border:1px solid #fdba74;border-radius:10px;padding:12px;margin-bottom:16px;'>"
            "<strong style='color:#ea580c;'>Ζητείται η άδειά σου για να γίνουν δημόσια (public)</strong>"
            "<p style='margin:4px 0 0 0;font-size:13.5px;color:#0f172a;'>Όλες οι νέες αλλαγές μπήκαν πρώτα ιδιωτικά για έλεγχο.</p>"
            "</div>"
        )
        action_plain = "Γράψε απλά ΝΑΙ στη συζήτησή μας για να γίνουν διαθέσιμες σε όλους τους χρήστες."
        action_html = "<strong>Τι χρειάζεται:</strong> Γράψε απλά <strong>ΝΑΙ</strong> στη συζήτησή μας αν επιτρέπεις να γίνουν δημόσια (public)."
    else:
        subtitle_plain = "Δεν έγινε καμία νέα αλλαγή από την προηγούμενη ενημέρωση."
        subtitle_html = f"{greeting} · {date_str} ({time_str} ώρα Ελλάδας) · <strong>Χωρίς νέες αλλαγές</strong>"
        banner_html = (
            "<div style='background:#f0fdf4;border:1px solid #86efac;border-radius:10px;padding:12px;margin-bottom:16px;'>"
            "<strong style='color:#166534;'>Καμία νέα αλλαγή από την προηγούμενη ενημέρωση</strong>"
            "<p style='margin:4px 0 0 0;font-size:13.5px;color:#0f172a;'>Δεν χρειάζεται καμία ενέργεια από εσένα.</p>"
            "</div>"
        )
        action_plain = "Δεν υπάρχουν νέες αλλαγές προς έγκριση."
        action_html = "<strong>Τι χρειάζεται:</strong> Τίποτα — όλα είναι όπως τα άφησες."

    lines = [
        f"{greeting} Ενημέρωση «Help Home» — {date_str} ({time_str} ώρα Ελλάδας)",
        f"Από: Mikey jr (Ανώτερος / Κύριος Agent) — {subtitle_plain}",
        "-" * 60,
        "",
        "1. ΤΙ ΑΛΛΑΞΕ ΑΠΟ ΤΗΝ ΠΡΟΗΓΟΥΜΕΝΗ ΕΝΗΜΕΡΩΣΗ",
        *[f"- {d['manager']}: {d['decision']}" for d in decisions],
        "",
        "2. ΝΕΕΣ ΕΡΩΤΗΣΕΙΣ ΧΡΗΣΤΩΝ",
        q_text,
        "",
        "3. ΤΙ ΧΡΕΙΑΖΕΤΑΙ",
        action_plain,
    ]
    plain_body = "\n".join(lines)

    html_items = "".join(
        f"<li style='margin-bottom:6px;color:{'#0f172a' if d['changed'] else '#64748b'};'>"
        f"<strong>{html.escape(d['manager'])}:</strong> {html.escape(d['decision'])}</li>"
        for d in decisions
    )
    html_body = f"""<!DOCTYPE html>
<html lang="el">
<body style="font-family: Arial, sans-serif; color: #0f172a; line-height: 1.6; max-width: 660px; margin: 0 auto; padding: 20px; background: #f8fafc;">
  <div style="background: #ffffff; border: 1px solid #e2e8f0; border-radius: 14px; padding: 22px;">
    <h2 style="color: #111111; margin: 0 0 4px 0;">Help Home — Ενημέρωση από Mikey jr</h2>
    <p style="color: #475569; margin: 0 0 14px 0; font-size: 13px;">{subtitle_html}</p>
    {banner_html}
    <h3 style="margin: 0 0 8px 0; font-size: 15px;">1. Τι άλλαξε από την προηγούμενη ενημέρωση</h3>
    <ul style="padding-left: 20px; margin: 0 0 16px 0; font-size: 14px;">{html_items}</ul>
    <h3 style="margin: 0 0 8px 0; font-size: 15px;">2. Νέες ερωτήσεις χρηστών</h3>
    <ul style="padding-left: 20px; margin: 0 0 16px 0; font-size: 14px;">{q_html}</ul>
    <p style="font-size: 14px; margin: 0;">{action_html}</p>
  </div>
</body>
</html>"""

    email_status = "dry_run"
    if not dry_run:
        (REPORTS_DIR / "analyzed_questions.json").write_text(
            json.dumps([{k: v for k, v in a.items() if k != "key"} for a in analyzed], ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        log_payload = {
            "timestamp": now.isoformat(),
            "reason": reason,
            "orchestrator": "mikey_jr",
            "owner_email": cfg["owner_email"],
            "policy": "fix_private_then_request_public_approval",
            "any_change": any_change,
            "catalog": catalog,
            "builds": builds,
            "new_questions": [{k: v for k, v in a.items() if k != "key"} for a in new_questions],
            "decisions": decisions,
        }
        (LOGS_DIR / f"{date_str}.json").write_text(json.dumps(log_payload, ensure_ascii=False, indent=2), encoding="utf-8")

        report_path = REPORTS_DIR / "latest_report.html"
        report_path.write_text(html_body, encoding="utf-8")
        (REPORTS_DIR / "latest_report.txt").write_text(plain_body, encoding="utf-8")

        email_status = "saved_locally (λείπουν τα SMTP credentials)"
        sent_ok = False
        if send_email:
            env_to = os.environ.get("REPORT_TO", "").strip()
            if env_to:
                recipients = [addr.strip() for addr in env_to.split(",") if addr.strip()]
            else:
                recipients = cfg.get("report_recipients", [cfg["owner_email"]])
            email_status = try_send_smtp(
                recipients=recipients,
                subject=subject_prefix,
                plain_body=plain_body,
                html_body=html_body,
            )
            sent_ok = email_status.startswith("sent_to_")

        # Save snapshot after a local run or after a successful email send
        if (not send_email) or sent_ok:
            state_to_save = {
                **curr_state,
                "updated_at": now.isoformat(),
            }
            if prev_state is None or any_change:
                LAST_STATE_PATH.write_text(json.dumps(state_to_save, ensure_ascii=False, indent=2), encoding="utf-8")
    else:
        report_path = REPORTS_DIR / "latest_report.html"

    print(f"[mikey_jr] Αναφορά αποθηκεύτηκε: {report_path}")
    print(f"[mikey_jr] Google Sheet: {sheet_status}")
    print(f"[mikey_jr] Νέες αλλαγές: {'ΝΑΙ' if any_change else 'ΟΧΙ'}")
    print(f"[mikey_jr] Νέες ερωτήσεις: {len(new_questions)} (σύνολο {len(analyzed)})")
    print(f"[mikey_jr] Κατάσταση email: {email_status}")
    return report_path


def try_send_smtp(recipients: list[str], subject: str, plain_body: str, html_body: str) -> str:
    host = (os.environ.get("SMTP_HOST") or "").strip()
    port = int((os.environ.get("SMTP_PORT") or "587").strip())
    user = (os.environ.get("SMTP_USER") or "").strip()
    password = (os.environ.get("SMTP_PASS") or "").replace(" ", "").strip()

    if not all([host, user, password]):
        return "skipped (δεν έχουν οριστεί SMTP_HOST / SMTP_USER / SMTP_PASS)"

    msg = EmailMessage()
    msg["From"] = user
    msg["To"] = ", ".join(recipients)
    msg["Subject"] = subject
    msg.set_content(plain_body)
    msg.add_alternative(html_body, subtype="html")

    with smtplib.SMTP(host, port, timeout=20) as smtp:
        smtp.starttls()
        smtp.login(user, password)
        smtp.send_message(msg, to_addrs=recipients)
    return f"sent_to_{','.join(recipients)}"


def daemon_loop() -> None:
    print("[mikey_jr] 24/7 Daemon ξεκίνησε — στέλνει report στις 09:00 & 17:00 Europe/Athens.")
    last_sent_slot = None
    while True:
        now = dt.datetime.now(ATHENS_TZ)
        today = now.strftime("%Y-%m-%d")
        slot = None
        if now.hour == 9 and now.minute == 0:
            slot = (today, "morning_09_00")
        elif now.hour == 17 and now.minute == 0:
            slot = (today, "afternoon_17_00")
        if slot and slot != last_sent_slot:
            run_cycle(send_email=True, reason=slot[1])
            last_sent_slot = slot
        time.sleep(30)


def main() -> None:
    parser = argparse.ArgumentParser(description="Help Home — Orchestrator Agent (Mikey jr)")
    parser.add_argument("--send-email", action="store_true", help="Προσπάθεια αποστολής μέσω SMTP")
    parser.add_argument(
        "--reason",
        default="afternoon_17_00",
        choices=["morning_09_00", "afternoon_17_00", "private_fix"],
    )
    parser.add_argument("--dry-run", action="store_true", help="Μόνο έλεγχος χωρίς αποθήκευση/αποστολή")
    parser.add_argument("--daemon", action="store_true", help="Λειτουργία 24/7 στις 09:00 & 17:00")
    args = parser.parse_args()

    if args.daemon:
        daemon_loop()
    else:
        run_cycle(send_email=args.send_email, reason=args.reason, dry_run=args.dry_run)


if __name__ == "__main__":
    main()
