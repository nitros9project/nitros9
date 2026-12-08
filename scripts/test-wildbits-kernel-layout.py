#!/usr/bin/env python3
"""Assemble the Wildbits Level 2 kernels and reject unsafe constant-page layouts.

After a write to DAT.Task the CPU fetches its next instruction through the new
task's map. Only the $FDxx constant page is the same in every map, so each
instruction that follows a task switch must be at or past $FD00. Nothing
else catches a violation: the kernel still assembles, and the system hangs
at boot (as it did after f31579fc made the code above these routines
smaller).
"""
import argparse
from pathlib import Path
import re
import subprocess
import tempfile

CONSTANT_PAGE = 0xFD00

# DAT.Task writes whose following instruction may lie below the page:
# - SubStrt..SubStrt+SubSiz (R.Flip0) is copied to low memory at boot and
#   runs from there; it switches to task 0.
# - IRQTaskSwitch returns to GrfDrv's map, whose slot 7 is the kernel block
#   while GrfDrv fits in one 8K block (vtio.asm, setupgrfdrv).
ALLOWED = ('IRQTaskSwitch',)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--lwasm', default='lwasm')
    parser.add_argument('--root', type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    root = args.root.resolve()
    source = (root / 'level2/modules/kernel/krn.asm').read_text()
    includes = ('defs', 'level2/modules/kernel', 'level2/wildbits', 'level2/wildbits/modules',
                'level1/modules/kernel', 'level1/wildbits/modules')
    with tempfile.TemporaryDirectory(prefix='wildbits-kernel-') as directory:
        work = Path(directory)
        (work / 'defsfile').write_text('Level equ 2\n use os9.d\n use scf.d\n use rbf.d\n use wildbits.d\n')
        for platform in ('jr2', 'k2'):
            command = [args.lwasm, '--6309', '--format=os9', '--no-warn=ifp1',
                       '--pragma=pcaspcr,nosymbolcase,condundefzero,undefextern,dollarnotlocal,noforwardrefmax',
                       '-Dwildbits=1', f'-D{platform}=1', '-I.']
            command += ['-I' + str(root / path) for path in includes]
            command += ['krn.asm', '--output=krn', '--map=krn.map', '--list=krn.list']

            (work / 'krn.asm').write_text(source)
            result = subprocess.run(command, cwd=work, capture_output=True, text=True)
            assert result.returncode == 0, result.stdout + result.stderr
            symbols = dict((name, int(value, 16)) for name, value in re.findall(
                r'Symbol: (\S+) .* = ([0-9A-Fa-f]+)', (work / 'krn.map').read_text()))
            page = CONSTANT_PAGE - symbols['Where']
            copied = range(symbols['SubStrt'], symbols['SubStrt'] + symbols['SubSiz'])
            # A missing (renamed) label leaves its write checked like the rest.
            allowed = {symbols[name] for name in ALLOWED if name in symbols}
            # sta, stb, clr (and 6309 ste) extended to DAT.Task
            store = re.compile(r'^([0-9A-F]{4}) ((?:B7|F7|7F|11B7)%04X)\s' % symbols['DAT.Task'])
            found, bad = 0, []
            for line in (work / 'krn.list').read_text().splitlines():
                match = store.match(line)
                if not match:
                    continue
                offset = int(match.group(1), 16)
                found += 1
                following = offset + len(match.group(2)) // 2
                if offset in copied or offset in allowed or following >= page:
                    continue
                bad.append(f'DAT.Task write at ${offset:04X} is followed by '
                           f'${symbols["Where"] + following:04X}, below ${CONSTANT_PAGE:04X}')
            assert found >= 5, (platform, 'too few DAT.Task writes found', found)
            assert not bad, (platform, bad)
            data = (work / 'krn').read_bytes()
            assert symbols['Where'] + len(data) == 0xFE00, (platform, hex(len(data)))
            assert symbols['FIRQVCT'] == symbols['KrnTail'], (platform, symbols['FIRQVCT'])
            print(f'{platform}: task-switch returns in the constant page, size, and tail passed')


if __name__ == '__main__':
    main()
