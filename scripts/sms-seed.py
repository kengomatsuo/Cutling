#!/usr/bin/env python3
"""sms-seed.py <sms.db> <customers.json>   puts each customer's incoming messages into a simulator's Messages, so a film's
take opens a thread that already holds the question it answers (Messages on the simulator has no service to receive one).

customers.json: [{"number": "+12025550191", "incoming": ["Hi! Is it ready?"]}, ...], oldest thread first. Earlier rows of
these numbers are removed first, so a second run leaves one thread per number; other threads are left alone. Messages must
not be running (the job script terminates it). The newest thread is dated now, the others a minute apart before it."""
import json, sqlite3, sys, time, uuid

db, spec = sys.argv[1], json.load(open(sys.argv[2]))
APPLE = 978307200  # 2001-01-01 in Unix seconds; Messages stores nanoseconds since then
me = "+12025550100"
con = sqlite3.connect(db)
# Messages' triggers call functions its own process registers; outside it they do nothing a seed needs.
for name, n in [("verify_chat", 1), ("after_delete_message_plugin", 2), ("before_delete_attachment_path", 2), ("delete_attachment_path", 1),
                ("delete_chat_background_before_deleting_chat", 1), ("is_mic_enabled", 0)]:
    con.create_function(name, -1, lambda *a: None)
con.create_function("guid_for_chat", -1, lambda *a: None)
cur = con.cursor()
now = int((time.time() - APPLE) * 1e9)
for i, c in enumerate(spec):
    num = c["number"]
    old = [r[0] for r in cur.execute("SELECT ROWID FROM handle WHERE id = ?", (num,))]
    for h in old:
        chats = [r[0] for r in cur.execute("SELECT chat_id FROM chat_handle_join WHERE handle_id = ?", (h,))]
        msgs = [r[0] for r in cur.execute("SELECT ROWID FROM message WHERE handle_id = ?", (h,))]
        cur.executemany("DELETE FROM chat_message_join WHERE message_id = ?", [(m,) for m in msgs])
        cur.executemany("DELETE FROM message WHERE ROWID = ?", [(m,) for m in msgs])
        cur.executemany("DELETE FROM chat_handle_join WHERE chat_id = ?", [(x,) for x in chats])
        cur.executemany("DELETE FROM chat WHERE ROWID = ?", [(x,) for x in chats])
        cur.execute("DELETE FROM handle WHERE ROWID = ?", (h,))
    cur.execute("INSERT INTO handle (id, country, service, uncanonicalized_id, person_centric_id) VALUES (?, 'us', 'SMS', ?, '')", (num, num))
    handle = cur.lastrowid
    cur.execute("""INSERT INTO chat (guid, style, state, account_id, chat_identifier, service_name, account_login, last_addressed_handle, successful_query)
                   VALUES (?, 45, 3, ?, ?, 'SMS', ?, ?, 1)""", (f"SMS;-;{num}", str(uuid.uuid4()).upper(), num, f"P:{me}", me))
    chat = cur.lastrowid
    cur.execute("INSERT INTO chat_handle_join (chat_id, handle_id) VALUES (?, ?)", (chat, handle))
    base = now - (len(spec) - 1 - i) * 60_000_000_000
    texts = c["incoming"]
    for j, text in enumerate(texts):
        at = base - (len(texts) - 1 - j) * 20_000_000_000
        cur.execute("""INSERT INTO message (guid, text, handle_id, service, account, account_guid, date, date_read, date_delivered,
                       is_delivered, is_finished, is_from_me, is_read, type, item_type)
                       VALUES (?, ?, ?, 'SMS', ?, ?, ?, ?, ?, 1, 1, 0, 1, 0, 0)""",
                    (str(uuid.uuid4()).upper(), text, handle, f"P:{me}", str(uuid.uuid4()).upper(), at, at, at))
        cur.execute("INSERT INTO chat_message_join (chat_id, message_id, message_date) VALUES (?, ?, ?)", (chat, cur.lastrowid, at))
con.commit()
print(f"seeded {len(spec)} threads in {db}")
