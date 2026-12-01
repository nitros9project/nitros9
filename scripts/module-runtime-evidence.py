"""Decode guest snapshots and require balanced per-process and kernel resources."""

def records(data):
    size = 878
    assert data and len(data) % size == 0, ('incomplete runtime evidence', len(data))
    result = []
    for offset in range(0, len(data), size):
        raw = data[offset:offset + size]
        word = lambda pos: int.from_bytes(raw[pos:pos + 2], 'big')
        assert raw[10:12] == b'GR', 'invalid runtime record'
        result.append(dict(role=chr(raw[0]), phase=raw[1], pid=raw[2], peer=raw[3],
            held=word(4), extra=word(6), sequence=word(8),
            dat=[word(12 + 0x40 + i * 2) for i in range(8)],
            links=[word(12 + 0x80 + i * 2) for i in range(8)],
            paths=list(raw[12 + 0x30:12 + 0x40]), flags=list(raw[524:588]),
            processes=list(raw[588:844]), tasks=list(raw[844:876]), active_paths=word(876)))
    return result


def group(state):
    slot = state['held'] // 8192
    while slot and not state['links'][slot]:
        slot -= 1
    return slot


def multiprocess(parent_data, child_data):
    parents = records(parent_data)
    assert len(parents) == 10
    cases = []
    for case, data in enumerate(child_data, 1):
        parent = parents[(case - 1) * 5:case * 5]
        child = records(data)
        assert len(child) == 5
        for role, states in [('P', parent), ('C', child)]:
            assert [s['phase'] for s in states] == list(range(5))
            assert all(s['role'] == role and s['sequence'] == case for s in states)
            assert len({s['pid'] for s in states}) == 1
        assert parent[1]['pid'] != child[0]['pid']
        assert all(s['peer'] == parent[1]['pid'] for s in child)
        assert all(s['peer'] == child[0]['pid'] for s in parent[1:])
        ps, cs = group(parent[1]), group(child[0])
        blocks = parent[1]['dat'][ps:ps + 2]
        assert blocks == child[0]['dat'][cs:cs + 2]
        assert parent[1]['links'][ps] == 1
        assert [s['links'][cs] for s in child] == [1, 1, 2, 1, 0]
        assert all(s['dat'][cs:cs + 2] == blocks for s in child[:4])
        assert child[4]['dat'][cs:cs + 2] == [0x333e] * 2
        assert all(s['dat'][ps:ps + 2] == [0x333e] * 2 for s in parent[2:])
        assert all(s['flags'][b] & 2 for s in child[:4] for b in blocks)
        assert all(child[4]['flags'][b] & 3 == 0 for b in blocks)
        for key in ('dat', 'links', 'paths'):
            assert parent[0][key] == parent[4][key], (case, 'parent resources changed', key)
        assert parent[4]['processes'][child[0]['pid']] == 0
        cases.append(dict(case=case, blocks=blocks, parent=parent, child=child))
    return cases


def resources(data, cycles):
    states = records(data)
    assert states[0]['phase'] == 0 and states[0]['sequence'] == 0
    assert states[-1]['phase'] == 2 and states[-1]['sequence'] == cycles
    assert [s['sequence'] for s in states] == [0] + list(range(100, cycles, 100)) + [cycles]
    baseline = None
    for state in states:
        assert state['role'] == 'L'
        metrics = dict(free_blocks=sum(v == 0 for v in state['flags']),
            processes=sum(v != 0 for v in state['processes'][1:]),
            tasks=sum(v != 0 for v in state['tasks']), paths=state['active_paths'])
        state['metrics'] = metrics
        if baseline is None:
            baseline = state
        for key in ('metrics', 'dat', 'links', 'paths'):
            assert state[key] == baseline[key], ('resource leak', state['sequence'], key, baseline[key], state[key])
    return dict(cycles=cycles, checkpoints=states, baseline=baseline['metrics'])


def kernel_contracts(data):
    """Level Two native probe: 12-byte header and two 512-byte descriptors."""
    assert len(data) == 1036, ('incomplete kernel contract evidence', len(data))
    assert data[:4] == b'KCP1', 'invalid kernel contract evidence'
    word = lambda offset: int.from_bytes(data[offset:offset+2], 'big')
    cycles, memory, paths, size = (word(n) for n in (4, 6, 8, 10))
    assert cycles == memory == paths == 16, ('missing kernel cycles', cycles, memory, paths)
    assert 0 < size < 0x6000 and size % 256 == 0, ('invalid baseline size', size)
    before, after = data[12:524], data[524:]
    assert before[0] == after[0] and before[0] != 0, 'process identity changed'
    assert before[7] == after[7] == size//256, 'page count not restored'
    assert before[0x40:0x50] == after[0x40:0x50], 'DAT mappings not restored'
    assert before[0x30:0x40] == after[0x30:0x40], 'local paths not restored'
    assert all(before[0x30:0x34]) and before[0x34:0x40] == bytes(12), 'unexpected initial paths'
    return dict(memory_cycles=memory, path_cycles=paths, data_bytes=size,
                pid=before[0], paths=list(after[0x30:0x40]),
                dat=[int.from_bytes(after[n:n+2], 'big') for n in range(0x40, 0x50, 2)])


def signal_contracts(data):
    """Eight rounds of eleven signal scenarios, including observed collisions."""
    assert len(data) == 1562, ('incomplete signal evidence', len(data))
    assert data[:6] == b'SGP3\x00\x08', 'invalid signal evidence header'
    paths_before = int.from_bytes(data[6:8], 'big')
    paths_after = int.from_bytes(data[8:10], 'big')
    assert 0 < paths_before == paths_after, 'active kernel path count changed'
    before, after = data[538:1050], data[1050:]
    pid = before[0]
    assert pid and after[0] == pid, 'parent identity changed'
    assert before[3] == after[3] == 0, 'child chain not empty'
    assert before[10] == after[10], 'parent priority not restored'
    assert before[0x30:0x40] == after[0x30:0x40], 'parent paths changed'
    assert all(before[0x30:0x34]) and before[0x34:0x40] == bytes(12), 'unexpected parent paths'
    cases = []
    for n in range(88):
        case, child, status, checked, error, pending = data[10+n*6:16+n*6]
        assert case == n % 11 + 1, ('missing/out-of-order signal case', n, case)
        assert child and child != pid, ('invalid child', n, child)
        assert status == (37,129,228,23,41,41,41,228,228,0,37)[case-1] and checked == 1, ('invalid result', n, status, checked)
        assert error == (0xE9 if case in (5,6) else 0), ('send result',case,error)
        assert pending == (128 if case in (5,6,7) else 228 if case in (8,9) else 37 if case == 11 else 0), ('pending signal',case,pending)
        cases.append(dict(round=n//11+1, case=case, pid=child, status=status, send_error=error, signal_slot=pending))
    return dict(rounds=8, children=88, parent=pid, active_paths=paths_after, cases=cases)


def signal_scope(data):
    """Eight controlled three-child ownership/broadcast rounds."""
    assert len(data) == 132 and data[:4] == b'SSC1', 'invalid signal scope evidence'
    cases = []
    for n in range(8):
        row = data[4+n*16:20+n*16]
        assert row[0] == n+1, 'missing scope round'
        assert all(row[1:4]) and len(set(row[1:4])) == 3, 'invalid scope children'
        assert row[4:] == bytes([224,224,128,0,0,0,0,228,228,228,224,0]), ('scope result', n, list(row))
        cases.append(dict(round=n+1, children=list(row[1:4]), rejected_kill=row[4], wait_statuses=list(row[11:14])))
    return dict(rounds=8, children=24, cases=cases)
