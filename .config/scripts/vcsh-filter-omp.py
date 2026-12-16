#!/usr/bin/env python3
import json
import pathlib
import sqlite3
import sys

KEEP_TABLES = {
    'auth_credentials',
    'auth_schema_version',
    'meta',
    'schema_version',
    'user_secrets',
}


def normalize(db_bytes: bytes) -> sqlite3.Connection:
    raw = bytearray(db_bytes)
    if len(raw) >= 20:
        raw[18:20] = b'\x01\x01'

    src = sqlite3.connect(':memory:')
    src.deserialize(raw)

    dst = sqlite3.connect(':memory:')
    for (sql,) in src.execute(
        "SELECT sql FROM sqlite_master WHERE type='table' AND sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY name"
    ):
        dst.execute(sql)

    for table in sorted(KEEP_TABLES):
        if not src.execute(
            "SELECT 1 FROM sqlite_master WHERE type='table' AND name=?", (table,)
        ).fetchone():
            continue
        cols = [row[1] for row in src.execute(f'PRAGMA table_info("{table}")')]
        order_col = 'id' if 'id' in cols else cols[0]
        rows = list(src.execute(f'SELECT * FROM "{table}" ORDER BY "{order_col}"'))

        if table == 'auth_credentials':
            normalized_rows = []
            for row in rows:
                row = list(row)
                if row[cols.index('credential_type')] == 'oauth':
                    data_idx = cols.index('data')
                    try:
                        data = json.loads(row[data_idx])
                        if isinstance(data, dict) and 'refresh' in data:
                            if 'access' in data:
                                data['access'] = 'expired'
                            if 'expires' in data:
                                data['expires'] = 0
                            row[data_idx] = json.dumps(
                                data, sort_keys=True, separators=(',', ':')
                            )
                    except json.JSONDecodeError:
                        pass
                if 'updated_at' in cols and 'created_at' in cols:
                    row[cols.index('updated_at')] = row[cols.index('created_at')]
                normalized_rows.append(tuple(row))
            rows = normalized_rows

        if rows:
            placeholders = ','.join('?' * len(cols))
            dst.executemany(f'INSERT INTO "{table}" VALUES ({placeholders})', rows)

    if src.execute(
        "SELECT 1 FROM sqlite_master WHERE type='table' AND name='auth_change_revision'"
    ).fetchone():
        dst.execute('INSERT INTO auth_change_revision (id, revision) VALUES (1, 1)')

    for (sql,) in src.execute(
        "SELECT sql FROM sqlite_master WHERE type IN ('index', 'trigger') AND sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY type, name"
    ):
        dst.execute(sql)

    dst.commit()
    return dst


def main() -> None:
    mode = sys.argv[1]
    if mode == '--clean':
        dst = normalize(sys.stdin.buffer.read())
        sys.stdout.buffer.write(dst.serialize())
    elif mode == '--textconv':
        dst = normalize(pathlib.Path(sys.argv[2]).read_bytes())
        sys.stdout.write('\n'.join(dst.iterdump()) + '\n')


if __name__ == '__main__':
    main()
