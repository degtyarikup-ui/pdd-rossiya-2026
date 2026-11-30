"""Bundle the same generator and CSP implementation as the Pages publisher."""
from pathlib import Path
from shutil import copyfile

here = Path(__file__).resolve().parent
tools = here.parents[1] / "tools"
target = here / ".bundle"
target.mkdir(exist_ok=True)
for path in (here / "entry.py", here / "runtime.py", tools / "blog_admin/generator.py", tools / "web_security.py"):
    copyfile(path, target / path.name)
