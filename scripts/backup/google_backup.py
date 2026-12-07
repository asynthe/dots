#!/usr/bin/env python3
"""Back up Google Calendar + Google Maps points into one dated tar.gz.

    google_backup.py [--out-dir DIR] [--takeout-dir DIR]

Writes <out-dir>/backup_YYYYmmdd_HHMMSS.tar.gz containing:

    calendar/primary.ics       primary calendar, events from 2 years back to 2 years ahead
    maps/my-maps/<name>.kml    My Maps that are link-shared (private ones come via Takeout)
    maps/takeout/...           saved/starred places, lists and My Maps from the newest
                               Google Takeout (Drive "Takeout" folder or --takeout-dir)
    MANIFEST.txt               what was captured, what was skipped, and why

Google has no saved-places API outside the EEA, so those come from a scheduled Takeout
export to Drive. Never deletes old archives. Uses the Google OAuth token Hermes keeps in
$HERMES_HOME (default ~/.local/share/hermes), and re-runs itself under the Hermes python
when the Google client libraries are not importable.
Scheduled by nix/modules/apps/google-backup.nix.
"""

import argparse
import datetime
import json
import os
import re
import shutil
import sys
import tarfile
import tempfile
import urllib.error
import urllib.request
import zipfile
from pathlib import Path

# --- Paths: edit here, or override per run with --out-dir / --takeout-dir
# (the nix unit passes both from sys.googleBackup.*). ---
OUT_DIR = Path.home() / "ben/backup/google"  # where backup_<stamp>.tar.gz files go
TAKEOUT_DIR = Path.home() / "Downloads"  # local takeout-*.zip drop folder (Drive is always checked)
HERMES_HOME = Path(os.environ.get("HERMES_HOME") or Path.home() / ".local/share/hermes")
TOKEN_PATH = HERMES_HOME / "google_token.json"

# Takeout top-level dirs that hold places: "Maps (your places)", "Maps", "My Maps", "Saved"
# (+ Spanish UI names). Everything else in a multi-product Takeout is ignored.
TAKEOUT_KEEP = re.compile(r"^Takeout/([^/]*Maps[^/]*|Saved|Guardado|Guardados|Mis mapas)/", re.I)
TAKEOUT_NAME = re.compile(r"^takeout-(\d{8}T\d{6}Z)(?:-\d+)?(?:-\d{3})?\.(zip|tgz)$")


def ensure_google_libs():
    """Re-exec under the Hermes python (it bundles google-api-python-client) if needed."""
    try:
        import google.oauth2.credentials  # noqa: F401
        import googleapiclient  # noqa: F401

        return
    except ImportError:
        pass
    if os.environ.get("GOOGLE_BACKUP_REEXEC"):
        raise SystemExit("google-api-python-client not importable, even under the Hermes python")
    hermes = shutil.which("hermes")
    if not hermes:
        raise SystemExit("google libs missing and no `hermes` on PATH to borrow its python from")
    wrapper = Path(hermes).resolve().read_text(errors="replace")
    m = re.search(r"^export HERMES_PYTHON='([^']+)'", wrapper, re.M)
    if not m:
        raise SystemExit(f"cannot find HERMES_PYTHON in {Path(hermes).resolve()}")
    os.environ["GOOGLE_BACKUP_REEXEC"] = "1"
    os.execv(m[1], [m[1], os.path.abspath(__file__), *sys.argv[1:]])


def google_service(api, version):
    from google.auth.transport.requests import Request
    from google.oauth2.credentials import Credentials
    from googleapiclient.discovery import build

    if not TOKEN_PATH.exists():
        raise SystemExit(f"no Google token at {TOKEN_PATH}; run the Hermes google-workspace setup")
    scopes = json.loads(TOKEN_PATH.read_text(encoding="utf-8")).get("scopes")
    creds = Credentials.from_authorized_user_file(str(TOKEN_PATH), scopes)
    if creds.expired and creds.refresh_token:
        creds.refresh(Request())
        data = json.loads(creds.to_json())
        data.setdefault("type", "authorized_user")
        TOKEN_PATH.write_text(json.dumps(data, indent=2), encoding="utf-8")
    if not creds.valid:
        raise SystemExit(f"Google token at {TOKEN_PATH} is invalid; re-run the setup")
    return build(api, version, credentials=creds, cache_discovery=False)


def safe_name(name):
    return re.sub(r'[/\\:*?"<>|\x00-\x1f]', "_", name).strip() or "untitled"


# --- calendar ---


def ics_fold(line, limit=75):
    """RFC 5545 line folding (char-based; fine for the text Calendar returns)."""
    out = []
    while len(line.encode("utf-8")) > limit:
        out.append(line[:limit])
        line = " " + line[limit:]
    out.append(line)
    return "\r\n".join(out)


def ics_esc(text):
    return (
        (text or "")
        .replace("\\", "\\\\")
        .replace(";", "\\;")
        .replace(",", "\\,")
        .replace("\n", "\\n")
    )


def ics_dt(d):
    """Google start/end dict ({'date'} or {'dateTime', 'timeZone'}) -> ICS property suffix."""
    if "date" in d:
        return f";VALUE=DATE:{d['date'].replace('-', '')}"
    date_part, time_part = d["dateTime"].split("T")
    hhmmss = re.split(r"[+\-Z]", time_part)[0].replace(":", "")
    stamp = f"{date_part.replace('-', '')}T{hhmmss}"
    if tz := d.get("timeZone"):
        return f";TZID={tz}:{stamp}"
    return f":{stamp}Z" if d["dateTime"].endswith("Z") else f":{stamp}"


def export_calendar(stage, notes):
    cal = google_service("calendar", "v3")
    now = datetime.datetime.now(datetime.UTC)
    span = datetime.timedelta(days=730)
    events, page = [], None
    while True:
        resp = (
            cal.events()
            .list(
                calendarId="primary",
                timeMin=(now - span).isoformat(),
                timeMax=(now + span).isoformat(),
                singleEvents=False,  # keep recurrence masters, not every occurrence
                maxResults=2500,
                pageToken=page,
            )
            .execute()
        )
        events += resp.get("items", [])
        if not (page := resp.get("nextPageToken")):
            break

    lines = [
        "BEGIN:VCALENDAR",
        "VERSION:2.0",
        "PRODID:-//meow//google-backup//EN",
        "CALSCALE:GREGORIAN",
    ]
    for e in events:
        if e.get("status") == "cancelled":
            continue
        lines += ["BEGIN:VEVENT", ics_fold(f"UID:{e.get('id', '')}@google.com")]
        lines.append(ics_fold(f"SUMMARY:{ics_esc(e.get('summary', '(no title)'))}"))
        for key, prop in (("start", "DTSTART"), ("end", "DTEND")):
            if key in e:
                lines.append(ics_fold(f"{prop}{ics_dt(e[key])}"))
        for key, prop in (("location", "LOCATION"), ("description", "DESCRIPTION")):
            if e.get(key):
                lines.append(ics_fold(f"{prop}:{ics_esc(e[key])}"))
        if (org := e.get("organizer", {})).get("email"):
            lines.append(
                ics_fold(
                    f"ORGANIZER;CN={ics_esc(org.get('displayName', ''))}:mailto:{org['email']}"
                )
            )
        lines += [ics_fold(rr) for rr in e.get("recurrence") or []]
        lines += [ics_fold(f"STATUS:{e.get('status', 'confirmed').upper()}"), "END:VEVENT"]
    lines.append("END:VCALENDAR")

    out = stage / "calendar/primary.ics"
    out.parent.mkdir(parents=True)
    out.write_text("\r\n".join(lines) + "\r\n", encoding="utf-8")
    if not events:
        notes.append("calendar: WARNING 0 events returned")
    notes.append(f"calendar: {len(events)} events -> calendar/primary.ics")


# --- maps ---


def export_my_maps(drive, stage, notes):
    q = "mimeType='application/vnd.google-apps.map' and trashed=false"
    maps = (
        drive.files().list(q=q, fields="files(id,name)", pageSize=1000).execute().get("files", [])
    )
    if not maps:
        notes.append("my-maps: none in Drive")
        return
    out_dir = stage / "maps/my-maps"
    out_dir.mkdir(parents=True)
    for m in maps:
        # Drive refuses to export maps; the public KML endpoint works when the map is link-shared.
        url = f"https://www.google.com/maps/d/kml?mid={m['id']}&forcekml=1"
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                body = r.read()
        except urllib.error.HTTPError as e:
            notes.append(
                f"my-maps: SKIPPED '{m['name']}' (HTTP {e.code}; private, via Takeout 'My Maps')"
            )
            continue
        if b"<kml" not in body[:500]:
            notes.append(f"my-maps: SKIPPED '{m['name']}' (response was not KML)")
            continue
        dest = out_dir / f"{safe_name(m['name'])}_{m['id'][:8]}.kml"
        dest.write_bytes(body)
        notes.append(
            f"my-maps: '{m['name']}' -> {dest.name} ({body.count(b'<Placemark')} placemarks)"
        )


def newest_takeout(drive, tmp, takeout_dir):
    """Return (stamp, [local archive paths]) for the newest Takeout, all parts of it."""
    from googleapiclient.http import MediaIoBaseDownload

    candidates = {}  # stamp -> [(source, ref, name)]
    q = "name contains 'takeout-' and trashed=false"
    for f in (
        drive.files().list(q=q, fields="files(id,name)", pageSize=1000).execute().get("files", [])
    ):
        if m := TAKEOUT_NAME.match(f["name"]):
            candidates.setdefault(m[1], []).append(("drive", f["id"], f["name"]))
    if takeout_dir.is_dir():
        for p in takeout_dir.iterdir():
            if m := TAKEOUT_NAME.match(p.name):
                candidates.setdefault(m[1], []).append(("local", p, p.name))
    if not candidates:
        return None, []
    stamp = max(candidates)
    parts, seen = [], set()
    for source, ref, name in sorted(candidates[stamp], key=lambda c: c[0] != "local"):
        if name in seen:  # same part downloaded and in Drive: use the local copy
            continue
        seen.add(name)
        if source == "local":
            parts.append(ref)
            continue
        dest = tmp / name
        with open(dest, "wb") as fh:
            dl = MediaIoBaseDownload(fh, drive.files().get_media(fileId=ref), chunksize=64 << 20)
            done = False
            while not done:
                _, done = dl.next_chunk()
        parts.append(dest)
    return stamp, parts


def extract_takeout(parts, stage):
    out_root = stage / "maps/takeout"
    count = 0

    def keep(name, read):
        nonlocal count
        if not TAKEOUT_KEEP.match(name) or ".." in name.split("/"):
            return
        dest = out_root / name.removeprefix("Takeout/")
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(read())
        count += 1

    for part in parts:
        if part.suffix == ".zip":
            with zipfile.ZipFile(part) as z:
                for info in z.infolist():
                    if not info.is_dir():
                        keep(info.filename, lambda i=info: z.read(i))
        else:
            with tarfile.open(part) as t:
                for mem in t.getmembers():
                    if mem.isfile():
                        keep(mem.name, lambda m=mem: t.extractfile(m).read())
    return count


def export_saved_places(drive, stage, tmp, takeout_dir, notes):
    dl = tmp / "dl"
    dl.mkdir()
    stamp, parts = newest_takeout(drive, dl, takeout_dir)
    if not parts:
        notes.append(
            f"saved-places: SKIPPED (no takeout-*.zip in Drive or {takeout_dir}; schedule Takeout "
            "'Maps (your places)' + 'Saved' + 'My Maps' -> Drive, every 2 months)"
        )
        return
    n = extract_takeout(parts, stage)
    taken = datetime.datetime.strptime(stamp, "%Y%m%dT%H%M%SZ").replace(tzinfo=datetime.UTC)
    age = (datetime.datetime.now(datetime.UTC) - taken).days
    notes.append(
        f"saved-places: {n} file(s) from takeout {stamp} ({len(parts)} part(s), {age} days old)"
    )
    if n == 0:
        notes.append("saved-places: WARNING that takeout has no Maps/Saved folders")


def main():
    ap = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    ap.add_argument(
        "--out-dir", type=Path, default=OUT_DIR, help=f"archive folder (default {OUT_DIR})"
    )
    ap.add_argument(
        "--takeout-dir",
        type=Path,
        default=TAKEOUT_DIR,
        help=f"local Takeout folder (default {TAKEOUT_DIR})",
    )
    args = ap.parse_args()
    ensure_google_libs()

    out_dir = args.out_dir.expanduser()
    out_dir.mkdir(parents=True, exist_ok=True)
    now = datetime.datetime.now().astimezone()
    archive = out_dir / f"backup_{now:%Y%m%d_%H%M%S}.tar.gz"
    notes = [f"created: {now.isoformat(timespec='seconds')}"]

    drive = google_service("drive", "v3")
    with tempfile.TemporaryDirectory(prefix="google-backup-") as tmpd:
        tmp = Path(tmpd)
        stage = tmp / "stage"
        stage.mkdir()

        export_calendar(stage, notes)
        export_my_maps(drive, stage, notes)
        export_saved_places(drive, stage, tmp, args.takeout_dir.expanduser(), notes)

        (stage / "MANIFEST.txt").write_text("\n".join(notes) + "\n", encoding="utf-8")
        partial = archive.with_name(archive.name + ".partial")
        with tarfile.open(partial, "w:gz") as tar:
            for p in sorted(stage.iterdir()):
                tar.add(p, arcname=p.name)
        os.replace(partial, archive)  # atomic: a failed run never leaves a half archive

    for n in notes:
        print(n, file=sys.stderr)
    print(f"{archive} ({archive.stat().st_size // 1024} KiB)")


if __name__ == "__main__":
    main()
