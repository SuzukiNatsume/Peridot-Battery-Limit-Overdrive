"""Build the flashable ZIP from a verified ADSP file set."""
import hashlib
import re
import sys
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "Peridot-Battery-Limit-Overdrive-v1.0.zip"

def build(payload):
    entries = {}
    for name in ("module.prop", "action.sh", "customize.sh", "post-fs-data.sh",
                 "stage-adsp.sh", "diagnose.sh", "skip_mount", "stock.sha256",
                 "replacement.sha256", "README.md"):
        entries["README.txt" if name == "README.md" else name] = (ROOT / name).read_bytes().replace(b"\r\n", b"\n")
    for line in entries["replacement.sha256"].decode().splitlines():
        digest, name = line.split()
        if not re.fullmatch(r"adsp(?:_dtb)?\.(?:mdt|b[0-9]{2})", name):
            raise ValueError(name)
        data = (payload / name).read_bytes()
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Checksum mismatch for {name}")
        entries["adsp-files/" + name] = data
    if len(entries) != 68:
        raise ValueError("Expected 58 distinct firmware files")
    with ZipFile(OUT, "w") as z:
        for name, data in entries.items():
            info = ZipInfo(name)
            info.create_system = 3
            info.external_attr = (0o100755 if name.endswith(".sh") else 0o100644) << 16
            z.writestr(info, data, compress_type=ZIP_DEFLATED)
    with ZipFile(OUT) as z:
        if z.testzip() or any(z.read(n) != data for n, data in entries.items()):
            raise ValueError("Archive verification failed")
    print(hashlib.sha256(OUT.read_bytes()).hexdigest(), OUT.name)

if __name__ == "__main__":
    build(Path(sys.argv[1]))
