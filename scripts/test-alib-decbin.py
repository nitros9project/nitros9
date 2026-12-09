#!/usr/bin/env python3
"""Execute the alib DEC_BIN routine on MC6809.

Requires MC6809, lwasm and lwlink. DEC_BIN is linked as a raw image with the
modules it needs and a driver that calls it once and stops.
"""
import importlib.util
import os
import subprocess
import tempfile
from pathlib import Path

ROOT=Path(os.environ.get('NITROS9DIR',Path(__file__).resolve().parents[1]))
ALIB=ROOT/'lib/alib'
spec=importlib.util.spec_from_file_location('rename_test',Path(__file__).with_name('test-rename.py'))
t=importlib.util.module_from_spec(spec);spec.loader.exec_module(t)
LOAD=0x2000;TEXT=0x3000;DATA=0x4000;RESULT=0x3100
DRIVER=f'''                    section   .text
start               ldx       #{TEXT}
                    ldu       #{DATA}
                    lds       #$5000
                    lbsr      DEC_BIN
                    std       {RESULT}
                    sty       {RESULT+2}
                    stx       {RESULT+4}
                    tfr       cc,a
                    sta       {RESULT+6}
done                bra       done
                    endsect
'''


def build(tmp):
    lwasm=[os.environ.get('LWASM','lwasm'),'--format=obj','--pragma=pcaspcr,condundefzero,undefextern,dollarnotlocal,noforwardrefmax,export','-I'+str(ALIB),'-I'+str(ROOT/'defs')]
    (tmp/'driver.as').write_text(DRIVER)
    objs=[]
    for name,src in [('driver',tmp/'driver.as')]+[(n,ALIB/(n+'.as')) for n in ('dec_bin','is_digit','is_termin','dectab')]:
        subprocess.run(lwasm+[str(src),'-o'+str(tmp/(name+'.o'))],check=True,capture_output=True);objs.append(str(tmp/(name+'.o')))
    (tmp/'raw.ld').write_text(f'section .text load {LOAD:#x}\n')
    subprocess.run([os.environ.get('LWLINK','lwlink'),'--format=raw','-s',str(tmp/'raw.ld'),'-o'+str(tmp/'image')]+objs,check=True,capture_output=True)
    return (tmp/'image').read_bytes()


def run(image,text):
    cfg=t.TestCfg({'trace':False,'verbosity':0});m=t.Memory(cfg);c=t.CPU(m,cfg)
    m.load(LOAD,image);m.load(TEXT,text);c.program_counter.set(LOAD)
    stop=LOAD+image.index(b'\x20\xfe')
    for _ in range(100000):
        if c.program_counter.value==stop:break
        c.get_and_call_next_op()
    else:raise AssertionError(('DEC_BIN did not return',text))
    word=lambda a:(m.read_byte(a)<<8)|m.read_byte(a+1)
    return word(RESULT),word(RESULT+2)-TEXT,word(RESULT+4),bool(m.read_byte(RESULT+6)&1)


if __name__=='__main__':
    with tempfile.TemporaryDirectory() as folder:
        image=build(Path(folder))
        # (text, value, offset of Y from the start, carry)
        cases=[(b'0 ',0,1,False),(b'7\r',7,1,False),(b'12345 ',12345,5,False),(b'65535,',65535,5,False),
               (b'00001\0',1,5,False),(b'-1 ',65535,2,False),(b'-32768 ',32768,6,False),
               # too large, too long, not numeric, empty
               (b'65536 ',0,5,True),(b'99999 ',0,1,True),(b'123456 ',0,7,True),(b'000001 ',0,7,True),
               (b'12a ',0,3,True),(b'\r',0,1,True),(b'- ',0,2,True)]
        for text,value,end,carry in cases:
            got=run(image,text)
            assert got==(value,end,TEXT,carry),(text,got,(value,end,TEXT,carry))
        print('DEC_BIN: values to 65535, the minus sign, terminators, and too large, too long, non-numeric and empty strings refused with zero PASS')
