"""Check the bytes received from tb_perf against its independent pipeline monitor."""
from pathlib import Path
import re

log = Path("sim_c.log").read_text()
uart = Path("uart.txt").read_bytes().replace(b"\r\r\n", b"\n").replace(b"\r\n", b"\n").decode("ascii")
assert "FAIL" not in uart and "FAIL" not in log and "PASS hardware" in log
assert uart.startswith("READY\n> STATS\nNo sample.")
samples = [tuple(map(int, line.split())) for line in re.findall(r"^WINDOW ([0-9 ]+)$", log, re.M)]
assert len(samples) in (5, 15)
names = ["", "FIB", "SUM", "SORT", "SELFTEST", "TEST ALU", "TEST MEM",
         "TEST BRANCH", "TEST FORWARD", "TEST HAZARD"]
# STATS immediately after SELFTEST must return the identical, frozen sample.
reports = re.findall(r"--- PIPELINE STATS / (.+?) ---\n"
                     r"Cycles +(\d+)\nInstructions +(\d+)\nLoad-use stalls +(\d+)\n"
                     r"Forwarded instructions +(\d+)\nRedirects +(\d+)\n"
                     r"CPI +([\d.]+)\nIPC +([\d.]+)", uart)
expected = [samples[4], *samples[4:13]]
assert len(reports) == len(expected), reports
def ratio(a, b):
    value = (100*a + b//2)//b
    return f"{value//100}.{value%100:02d}"
for report, sample in zip(reports, expected):
    tag, c, i, s, f, r = sample
    assert report == (names[tag],str(c),str(i),str(s),str(f),str(r),ratio(c,i),ratio(i,c)),report
    assert c == i + s + 2*r, report
assert "Groups passed  5/5" in uart
groups = [tuple(map(int, row)) for row in re.findall(
    r"Cycles=(\d+)  Inst=(\d+)  Stalls=(\d+)  Fwd=(\d+)  Redirects=(\d+)\nStatus  PASS", uart)]
deltas = []
baseline = (0,)*5
for sample in samples[:5]:
    deltas.append(tuple(a-b for a,b in zip(sample[1:],baseline)))
    baseline = sample[1:]
assert groups == deltas + [s[1:] for s in samples[8:13]]
assert deltas[3] == (5,5,0,4,0) and deltas[4] == (16,11,3,4,1)
rows = re.findall(r" +([0-9A-F]{8}) +([0-9A-F]{8}) +OK$",uart,re.M)
assert len(rows) == 30*(len(groups)//5) and all(a==b for a,b in rows)
if len(samples)==15:
    assert uart.count("Groups passed  1/1")==5
    for cmd,reply in [("FIB 10","RESULT = 55"),("SUM 100","RESULT = 5050"),
                      ("SORT 5 2 9 1 3","RESULT = 1 2 3 5 9"),("TEST WRONG","ERR"),
                      ("?","PONG"),("1","ERR"),("0","ERR"),("@L00=0","OK"),
                      ("@L00=1","OK"),("@C","OK"),("@D1234","OK")]:
        assert f"> {cmd}\n{reply}\n" in uart,cmd
    for command in ('FIB 48','SUM 65536','SORT 2147483648','@L16=1'):
        assert f"> {command}\nERR\n" in uart
    assert "> FIB 47\nRESULT = 2971215073\n" in uart
    assert "> SORT -2147483648 2147483647 0 -3\nRESULT = -2147483648 -3 0 2147483647\n" in uart
    assert "TEST ALU | MEM | BRANCH | FORWARD | HAZARD" in uart
    assert "STATS   last algorithm" in uart
Path('transcript.txt').write_text(uart,encoding="ascii")
print(f"PASS {len(samples)} windows, {len(rows)} comparisons, {len(reports)} reports")
