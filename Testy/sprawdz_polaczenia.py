"""Audit the assembled SDRAM data lanes, byte masks and CPLD rank selects."""
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as work:
    xml = Path(work) / "schemat.xml"
    subprocess.run(["kicad-cli", "sch", "export", "netlist", "--format", "kicadxml",
                    "-o", str(xml), str(root / "Hardware/Z3RAM512.kicad_sch")], check=True)
    tree = ET.parse(xml)
parts = {p.get("ref"): p for p in tree.findall(".//components/comp")}
nets = {}
for net in tree.findall(".//nets/net"):
    for node in net:
        nets[node.get("ref"), node.get("pin")] = (net.get("name"), node.get("pinfunction", ""))

constraints = (root / "RTL/GottaGoFaZt3r.ucf").read_text()
# The Zorro connector multiplexes A8-A31 with the data bus.
pinmap = re.findall(r'NET\s+"([^"]+)"\s+LOC\s*=\s*"P(\d+)"', constraints)
assert len(pinmap) == len(set(port for port, _ in pinmap)) == len(set(pin for _, pin in pinmap)) == 81
for port, pin in pinmap:
    m = re.fullmatch(r"(\w+?)(?:<(\d+)>)?", port)
    signal, index = m[1], m[2] or ""
    if signal == "A" and int(index) >= 8:
        signal = "AD"
    if signal == "DQM_n":
        signal = "DQM"
    if signal == "RST_n":
        signal = "IORST_n"
    net = "~{" + signal[:-2] + index + "}" if signal.endswith("_n") else signal + index
    assert nets["U6",pin][0] == "/" + net, (port, pin, net, nets["U6",pin])
ranks = [(35, 9, 7), (60, 10, 8), (34, 13, 11), (33, 14, 12)]
for number, (pin, low, high) in enumerate(ranks):
    select = f"/~{{CS{number}}}"
    assert re.search(fr'NET\s+"CS_n<{number}>"\s+LOC\s*=\s*"P{pin}"', constraints)
    assert nets["U6", str(pin)][0] == select
    actual_select = {ref for (ref, _), (net, _) in nets.items() if net == select}
    assert actual_select == {"U6", f"U{low}", f"U{high}"}
    for ref, first_bit in [(f"U{low}", 0), (f"U{high}", 16)]:
        assert parts[ref].findtext("value") == "AS4C32M16SC"
        assert set(p for (r, p) in nets if r == ref) == {str(p) for p in range(1, 55)}
        assert nets[ref, "19"][0] == select
        for pin, net in [(17, "/~{CAS}"), (18, "/~{RAS}"), (16, "/~{WE}"),
                         (20, "/BA0"), (21, "/BA1"), (37, "/CKE"), (38, "/MEMCLK")]:
            assert nets[ref, str(pin)][0] == net, (ref, pin, net)
        data = {}
        for (r, p), (net, function) in nets.items():
            if r != ref:
                continue
            signal = function.split("_")[0]
            match = re.fullmatch(r"DQ(\d+)", signal)
            if match:
                bit = int(net.removeprefix("/MD"))
                local_bit = int(match[1])
                assert bit not in data and local_bit not in data.values()
                data[bit] = local_bit
                mask_pad = "15" if local_bit < 8 else "39"
                assert nets[ref, mask_pad][0] == f"/DQM{bit // 8}"
            if re.fullmatch(r"A\d+", signal):
                assert net == "/M" + signal
        assert set(data) == set(range(first_bit, first_bit + 16))
        assert set(data.values()) == set(range(16))
print("PASS: 81 unique UCF pin assignments match the schematic; 8 x 54 SDRAM pins present; 4 rank selects; 128 data pins and byte masks; SDRAM control/address nets")
