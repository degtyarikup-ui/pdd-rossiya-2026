"""Read one illustrated question and validate its editorial timing."""
import json
from pathlib import Path

APP = Path(__file__).resolve().parents[2]

class Episode:
    def __init__(self, path):
        self.dir = path.resolve().parent
        self.data = json.loads(path.read_text(encoding="utf-8"))
        config = self.data
        category = config["category"]
        if category not in ("ab", "cd"):
            raise ValueError("category: ab или cd")
        root = APP / "assets/countries/ru"
        tickets = json.loads((root / f"questions/questions_{category}.json").read_text())["tickets"]
        self.question = next(q for ticket in tickets for q in ticket["questions"]
                             if (q["ticketNumber"], q["questionNumber"]) == (config["ticket"], config["question"]))
        self.image = root / f"images/questions_{category}/{self.question['image']}.webp"
        if not self.image.is_file():
            raise ValueError("Для этого формата нужен билет с иллюстрацией")
        self.correct, = [i for i, a in enumerate(self.question["answers"]) if a["correct"]]
        self.lines = config["lines"]
        if not 1 <= len(self.lines) <= 3 or " ".join(line[0] for line in self.lines) != self.question["question"]:
            raise ValueError("Разбейте точный текст вопроса на 1–3 строки")
        self.tap = config["tap"]
        self.oval = config["oval"]
        self.reply_start = self.tap + 3.65
        self.end = config["main_end"]
        self.captions = config["captions"]
        prev = .83
        for _, start, end in self.lines:
            if not prev <= start < end:
                raise ValueError("Проверьте порядок проходов синего маркера")
            prev = end
        if not (prev + .45 <= self.tap - .36 and self.tap + 3.59 <= self.oval[0] < self.oval[1] < self.end - .44):
            raise ValueError("Нажатие и обводка должны оставлять время для движения руки и трёх секунд отсчёта")
        prev = self.reply_start
        for start, end, text in self.captions:
            if not prev <= start < end <= self.end or not 1 <= len(text.split()) <= 2:
                raise ValueError("Проверьте слова и время субтитров")
            prev = end
        self.motion_blur = [(line[2]-.01,line[2]+.20) for line in self.lines]
        self.motion_blur += [(self.oval[0]-.56,self.oval[0]-.02),(self.oval[1]+.01,self.oval[1]+.41)]
