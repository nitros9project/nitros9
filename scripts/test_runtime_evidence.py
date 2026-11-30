import importlib.util
from pathlib import Path
import unittest

spec=importlib.util.spec_from_file_location('runtime',Path(__file__).with_name('module-runtime-evidence.py'))
runtime=importlib.util.module_from_spec(spec);spec.loader.exec_module(runtime)

def checkpoint(sequence,phase):
    raw=bytearray(878)
    raw[:3]=bytes([ord('L'),phase,3])
    raw[8:10]=sequence.to_bytes(2,'big');raw[10:12]=b'GR'
    raw[524:588]=bytes([1]*8+[0]*56)
    raw[589:592]=b'\x01\x02\x03'
    raw[844:848]=b'\x01'*4
    raw[876:878]=(5).to_bytes(2,'big')
    return raw

class ResourceEvidenceTests(unittest.TestCase):
    def test_balanced_checkpoints(self):
        result=runtime.resources(checkpoint(0,0)+checkpoint(100,1)+checkpoint(200,2),200)
        self.assertEqual(result['baseline'],dict(free_blocks=56,processes=3,tasks=4,paths=5))

    def test_each_resource_leak_is_rejected(self):
        for offset in (524+8,588+4,844+4,877):
            with self.subTest(offset=offset):
                last=checkpoint(100,2);last[offset]+=1
                with self.assertRaisesRegex(AssertionError,'resource leak'):
                    runtime.resources(checkpoint(0,0)+last,100)

    def test_process_mapping_and_path_leaks_are_rejected(self):
        for offset in (12+0x40,12+0x80,12+0x30):
            last=checkpoint(100,2);last[offset]=1
            with self.assertRaisesRegex(AssertionError,'resource leak'):
                runtime.resources(checkpoint(0,0)+last,100)

    def test_incomplete_or_shortened_run_is_rejected(self):
        for data in (b'',checkpoint(0,0)[:-1],checkpoint(0,0)+checkpoint(100,2)):
            with self.assertRaises(AssertionError):runtime.resources(data,1000)

    def test_missing_checkpoint_is_rejected(self):
        with self.assertRaises(AssertionError):
            runtime.resources(checkpoint(0,0)+checkpoint(200,2),200)



def ownership_fixture():
    parents=[];children=[]
    for case in (1,2):
        child=[]
        for role,pid,peer,slot,output in [('P',3,4,4,parents),('C',4,3,5,child)]:
            for phase in range(5):
                raw=bytearray(878);raw[:4]=bytes([ord(role),phase,pid,peer if phase or role=='C' else 0])
                raw[4:6]=(slot*8192).to_bytes(2,'big');raw[8:10]=case.to_bytes(2,'big');raw[10:12]=b'GR'
                dat=[0x333e]*8;links=[0]*8
                if (role=='P' and phase==1) or (role=='C' and phase<4):
                    dat[slot:slot+2]=[20,21];links[slot]=[1,1,2,1,0][phase] if role=='C' else 1
                    raw[524+20:524+22]=b'\x02\x02'
                for i,v in enumerate(dat):raw[12+0x40+i*2:12+0x42+i*2]=v.to_bytes(2,'big')
                for i,v in enumerate(links):raw[12+0x80+i*2:12+0x82+i*2]=v.to_bytes(2,'big')
                output.append(raw)
        children.append(b''.join(child))
    return b''.join(parents),children


class OwnershipEvidenceTests(unittest.TestCase):
    def test_two_processes_and_both_orders(self):
        parent,children=ownership_fixture()
        self.assertEqual(len(runtime.multiprocess(parent,children)),2)

    def test_stale_mapping_and_lost_child_reference_are_rejected(self):
        parent,children=ownership_fixture()
        broken=bytearray(parent);broken[2*878+12+0x40+8:2*878+12+0x42+8]=(20).to_bytes(2,'big')
        with self.assertRaises(AssertionError):runtime.multiprocess(broken,children)
        broken=bytearray(children[0]);broken[2*878+12+0x80+11]=1
        with self.assertRaises(AssertionError):runtime.multiprocess(parent,[broken,children[1]])


class KernelContractEvidenceTests(unittest.TestCase):
    def packet(self):
        header=b'KCP1'+(16).to_bytes(2,'big')*3+(0x800).to_bytes(2,'big')
        descriptor=bytearray(512)
        descriptor[0]=7; descriptor[7]=8
        descriptor[0x30:0x34]=bytes([1,2,3,4])
        descriptor[0x40:0x50]=bytes(range(16))
        return header+descriptor+descriptor

    def test_complete_native_cycles(self):
        result=runtime.kernel_contracts(self.packet())
        self.assertEqual(result['memory_cycles'],16)
        self.assertEqual(result['path_cycles'],16)

    def test_missing_cycles_or_changed_resources_fail(self):
        for offset in (0,5,7,9,11,524,524+7,524+0x34,524+0x40):
            with self.subTest(offset=offset):
                data=bytearray(self.packet());data[offset]^=1
                with self.assertRaises(AssertionError):runtime.kernel_contracts(data)
        for data in (b'',self.packet()[:-1],self.packet()+b'x'):
            with self.assertRaises(AssertionError):runtime.kernel_contracts(data)


class SignalContractEvidenceTests(unittest.TestCase):
    def packet(self):
        descriptor=bytearray(512);descriptor[0]=5
        descriptor[0x30:0x34]=bytes([2,1,1,4])
        records=bytearray()
        for n in range(88):
            case=n%11+1
            error=0xE9 if case in (5,6) else 0
            pending=128 if case in (5,6,7) else 228 if case in (8,9) else 37 if case==11 else 0
            records+=bytes([case,4,(37,129,228,23,41,41,41,228,228,0,37)[case-1],1,error,pending])
        return b'SGP3\x00\x08'+b'\x00\x07'*2+records+descriptor+descriptor

    def test_complete_signal_rounds(self):
        result=runtime.signal_contracts(self.packet())
        self.assertEqual(result['children'],88)
        self.assertEqual(result['rounds'],8)

    def test_bad_pid_status_case_and_missing_evidence_fail(self):
        for offset in (0,5,6,8,10,11,12,13,14,15,10+87*6,538,1050,1050+3,1050+10,1050+0x34):
            with self.subTest(offset=offset):
                data=bytearray(self.packet());data[offset]^=1
                with self.assertRaises(AssertionError):runtime.signal_contracts(data)
        for data in (b'',self.packet()[:-1],self.packet()+b'x'):
            with self.assertRaises(AssertionError):runtime.signal_contracts(data)

    def test_rejected_kill_evidence_is_not_success(self):
        for case in (8,9):
            data=bytearray(self.packet())
            offset=10+(case-1)*6
            data[offset+4]=0xE9
            if case==9:
                data[offset+2]=41
                data[offset+5]=128
            with self.subTest(case=case):
                with self.assertRaises(AssertionError):runtime.signal_contracts(data)


class SignalScopeEvidenceTests(unittest.TestCase):
    def packet(self):
        return b'SSC1' + b''.join(bytes([n,4,5,6,224,224,128,0,0,0,0,228,228,228,224,0]) for n in range(1,9))

    def test_complete_scope(self):
        result=runtime.signal_scope(self.packet())
        self.assertEqual(result['rounds'],8)
        self.assertEqual(result['children'],24)

    def test_missing_or_changed_scope_fails(self):
        packet=self.packet()
        for offset in range(len(packet)):
            # Changing a valid PID to a different valid PID is permitted.
            if offset>=4 and (offset-4)%16 in (1,2,3):
                continue
            with self.subTest(offset=offset):
                data=bytearray(packet);data[offset]^=1
                with self.assertRaises(AssertionError):runtime.signal_scope(data)
        for data in (b'',packet[:-1],packet+b'x'):
            with self.assertRaises(AssertionError):runtime.signal_scope(data)
        for ids in (bytes([0,5,6]),bytes([4,4,6])):
            data=bytearray(packet);data[5:8]=ids
            with self.assertRaises(AssertionError):runtime.signal_scope(data)


if __name__ == '__main__':
    unittest.main()
