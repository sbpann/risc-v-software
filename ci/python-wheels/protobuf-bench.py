"""Decode many protobuf messages into Python dicts, as a database client does.

300 queries of 300 records (90,000 messages), and one record written per query.
Uses only the protobuf package. Choose the backend with
PROTOCOL_BUFFERS_PYTHON_IMPLEMENTATION=upb or =python.
"""

import hashlib
import json
import sys
import time

from google.protobuf import struct_pb2
from google.protobuf.internal import api_implementation


def record(n: int) -> dict:
    return {
        "kind": "chat", "parent_id": "parent-0001", "record_id": f"record-{n:04d}",
        "attempt": 1, "started_at": "2026-12-25T08:00:00Z", "day": "2026-12-25",
        "tier": "tier-3", "model": "example-model", "held": 1, "held_from": {"daily": 1},
        "expires_at": "2027-12-25T08:00:00Z", "ended_at": "2026-12-25T08:00:30Z",
        "charged": 1, "refunded": 0, "state": "finished", "text_sent": True,
        "question_chars": 5, "answer_chars": 5,
    }  # fmt: skip


def to_python(value):
    kind = value.WhichOneof("kind")
    if kind == "struct_value":
        return {k: to_python(v) for k, v in value.struct_value.fields.items()}
    return getattr(value, kind)


def main() -> None:
    queries = int(sys.argv[1]) if len(sys.argv) > 1 else 300
    stored = []
    for n in range(300):
        message = struct_pb2.Struct()
        message.update(record(n))
        stored.append(message.SerializeToString(deterministic=True))

    digest = hashlib.sha256()
    decoded = 0
    wall, cpu = time.perf_counter(), time.process_time()
    for query in range(queries):
        for raw in stored:
            message = struct_pb2.Struct()
            message.ParseFromString(raw)
            row = {k: to_python(v) for k, v in message.fields.items()}
            decoded += 1
        message = struct_pb2.Struct()
        message.update(row | {"attempt": query})
        written = struct_pb2.Struct()
        written.ParseFromString(message.SerializeToString())
        # The decoded values, not the bytes: the two backends may order map entries differently.
        fields = {k: to_python(v) for k, v in written.fields.items()}
        digest.update(json.dumps(fields, sort_keys=True).encode())
    wall, cpu = time.perf_counter() - wall, time.process_time() - cpu
    print(
        f"{api_implementation.Type():6} {decoded} messages of {len(stored[0])} bytes:"
        f" {wall:.1f} s wall, {cpu:.1f} s CPU, {cpu / decoded * 1e6:.0f} us each,"
        f" check {digest.hexdigest()[:12]}"
    )


if __name__ == "__main__":
    main()
