"""Download and prepare the model files. A file that is already there is kept."""

import argparse
import hashlib
import os
import shutil
import subprocess
import sys
from pathlib import Path

TERMINAL = Path(os.environ["STRATA_TERMINAL"])
sys.path.insert(0, str(TERMINAL))
from strata_control import qwen4_family as fam  # noqa: E402

GLIMMER_ENGINE = os.environ["STRATA_GLIMMER"]
HUGGING_FACE = "https://huggingface.co"

QWEN_BUILD = "UD-Q4_K_XL"
QWEN_URL = f"{HUGGING_FACE}/unsloth/Qwen4-35B-A3B-GGUF/resolve/252c8a4e6592fd0e6e9a603f0230eb55eddcbe5c/{QWEN_BUILD}"
QWEN_SHARDS = {
    f"Qwen4-35B-A3B-{QWEN_BUILD}-00001-of-00002.gguf": "df7f699db92f4950ec820c89925eb40d912ea6a4c3f0388610b37ffe8a9421e6",
    f"Qwen4-35B-A3B-{QWEN_BUILD}-00002-of-00002.gguf": "419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4",
}

GLIMMER_MODEL = "Muse-Glimmer-1.5-30B-UD-Q4_K_XL.gguf"
GLIMMER_DRAFTER = "dflash-Muse-Glimmer-1.5-30B-Q4_K.gguf"
GLIMMER_FILES = {
    GLIMMER_MODEL: (
        "unsloth/Muse-Glimmer-1.5-30B-GGUF/resolve/3fd47b689ebdc2e160b537717cae869a85e1811a",
        "638bff03d01a73b9a6efb869f8044e629f42664e947d1fc41956cdc192d584fa",
    ),
    GLIMMER_DRAFTER: (
        "ISTA-DASLab/Muse-Glimmer-1.5-30B-GSQ-RCO-GGUF/resolve/50d3ef7c9a9df569ab7ada95cb9bd816bb9279e1",
        "c3e5501f312c505bd77debe4094e45a192aa7b06ec0d7e3a7a3ce0492b15d076",
    ),
}


def run(*command):
    if subprocess.run(list(map(str, command))).returncode:
        sys.exit("A setup step failed. Run strata-setup again. It keeps finished files.")


def tool(name, *args):
    run(sys.executable, TERMINAL / name, *args)


def create(target, build):
    if target.exists():
        return
    partial = target.with_name(target.name + ".part")
    if partial.is_dir():
        shutil.rmtree(partial)
    target.parent.mkdir(parents=True, exist_ok=True)
    build(partial)
    partial.rename(target)


def link(source, target):
    if subprocess.run(["cp", "--reflink=always", source, target]).returncode:
        target.unlink(missing_ok=True)
        os.link(source, target)


def link_tree(source, target):
    if source.is_file():
        link(source, target)
        return
    target.mkdir()
    for entry in source.iterdir():
        link_tree(entry, target / entry.name)


def download(target, url, digest):
    def fetch(partial):
        resumable = target.with_name(target.name + ".download")
        retry = ("--retry", "5", "--retry-all-errors")
        run("curl", "-fL", *retry, "-C", "-", "-o", resumable, url)
        with resumable.open("rb") as stream:
            if hashlib.file_digest(stream, "sha256").hexdigest() != digest:
                resumable.unlink()
                sys.exit(f"{target.name}: wrong sha256. Run the setup again.")
        resumable.rename(partial)

    create(target, fetch)


class Qwen:
    def __init__(self, data_dir):
        self.files = data_dir / "models/qwen4-35b-a3b"
        self.pack = data_dir / "packs/qwen4"
        self.trunk = self.files / fam.gguf_trunk_view(QWEN_BUILD)

    def find_source(self, folder):
        for root in (folder, folder / "qwen4"):
            files, pack = root / "models/qwen4-35b-a3b", root / "data/packs/qwen4"
            if files.is_dir() and pack.is_dir():
                return files, pack
        return None

    def seed(self, source):
        source_files, source_pack = source
        for entry in sorted(source_files.iterdir()):
            create(self.files / entry.name, lambda partial: link_tree(entry, partial))

        def seed_pack(partial):
            link_tree(source_pack, partial)
            record = partial / "compat-bf16.json"
            if record.is_file():
                old_trunk = source_files / self.trunk.name
                replacement = record.with_name(record.name + ".new")
                replacement.write_text(record.read_text().replace(str(old_trunk), str(self.trunk)))
                replacement.replace(record)

        create(self.pack, seed_pack)

    def split_trunk(self, target):
        shard = self.files / next(iter(QWEN_SHARDS))
        split_args = fam.gguf_split_args(QWEN_BUILD)
        tool("tools/qwen4_split_gguf.py", "--gguf", shard, "--out", target, *split_args)

    def build_pack(self, target):
        tool("tools/iq_pack.py", "--gguf", self.trunk, "--out", target, "--compat-bf16")

    def build_drafter(self, target):
        work = self.files / fam.GGUF_MTP_WORKDIR
        packed = work / fam.GGUF_MTP_PACKED
        fetch, pack, make = fam.GGUF_MTP_CHAIN
        work.mkdir(parents=True, exist_ok=True)
        repository = f"{HUGGING_FACE}/{fam.MTP_REPO}/resolve/{fam.HF_REVISION}/"
        tool(fetch, "fetch", "--out", work, "--repo", repository)
        tool(pack, "--src", work, "--experts", "q8_0", "--out", packed)
        tool(make, "--gguf", packed, "--out", target)
        shutil.copy(TERMINAL / "data/draft_vocab.bin", target / "draft_vocab.bin")
        shutil.rmtree(work)

    def prepare(self):
        self.files.mkdir(parents=True, exist_ok=True)
        for name, digest in QWEN_SHARDS.items():
            download(self.files / name, f"{QWEN_URL}/{name}", digest)
        create(self.trunk, self.split_trunk)
        create(self.pack, self.build_pack)
        fam.ensure_gguf_profile(self.files / fam.GGUF_PROFILE_FILE, backend="cuda")
        create(self.files / fam.GGUF_MTP_RT, self.build_drafter)


class Glimmer:
    def __init__(self, data_dir):
        self.files = data_dir / "models/muse-glimmer-1.5-30b"

    def find_source(self, folder):
        for root in (folder / "models", folder):
            if all((root / name).is_file() for name in GLIMMER_FILES):
                return root
        return None

    def seed(self, source):
        self.files.mkdir(parents=True, exist_ok=True)
        for name in GLIMMER_FILES:
            create(self.files / name, lambda partial: link(source / name, partial))

    def export_tokenizer(self, target):
        run(GLIMMER_ENGINE, "--export-tokenizer", self.files / GLIMMER_MODEL, target)

    def prepare(self):
        self.files.mkdir(parents=True, exist_ok=True)
        for name, (repository, digest) in GLIMMER_FILES.items():
            download(self.files / name, f"{HUGGING_FACE}/{repository}/{name}", digest)
        create(self.files / "tokenizer", self.export_tokenizer)


MODELS = {"qwen": Qwen, "glimmer": Glimmer}

parser = argparse.ArgumentParser(
    prog="strata-setup",
    usage="strata-setup [-h] [--from DIR] [qwen|glimmer|all]",
    description=__doc__,
)
parser.add_argument("data_dir", type=Path, help=argparse.SUPPRESS)
parser.add_argument("model", nargs="?", default="all", choices=[*MODELS, "all"])
parser.add_argument(
    "--from",
    dest="source",
    metavar="DIR",
    type=Path,
    help="reuse the files of an earlier Strata folder (reflink, else hard link)",
)
options = parser.parse_args()

selected = [
    model(options.data_dir)
    for name, model in MODELS.items()
    if options.model in (name, "all")
]

if options.source:
    folder = options.source.absolute()
    sources = [model.find_source(folder) for model in selected]
    if not all(sources):
        parser.error(f"--from: {options.source} does not hold the files of every selected model")
    for model, source in zip(selected, sources):
        model.seed(source)

for model in selected:
    model.prepare()
print("The model files are ready in", options.data_dir)
