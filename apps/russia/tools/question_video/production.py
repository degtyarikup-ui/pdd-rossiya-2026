"""Compile the editorial plan against RU/AB sources. Local files only, no publishing."""
import argparse
from collections import Counter, defaultdict
import csv
import json
import os
from pathlib import Path

if __package__:
    from . import catalog
else:
    import catalog

HERE = Path(__file__).resolve().parent
PLAN = catalog.APP / 'docs/video/question-lessons/plan.tsv'
METHODS = {
    'С': ('Схема движения', 'Подписать своё направление. Остановить в спорной точке, проверить приоритет и проиграть решение.'),
    'Г': ('Акцент на рисунке', 'Сначала целый исходный кадр, затем крупная деталь. Вернуться к тому же ракурсу.'),
    'П': ('Сравнение', 'Сохранить масштаб. Выделить различие, меняющее решение. Проверить оба случая по отдельности.'),
    'Ш': ('Шкала и расстояние', 'Отметить начало и конец измерения, единицы и смысл границы. Не выдавать перспективу рисунка за точный масштаб.'),
    '3': ('Объёмная сцена', 'Зафиксировать исходный ракурс. Повернуть камеру только для раскрытия скрытого признака. Проверить геометрию.'),
    'В': ('Взгляд водителя', 'Показать доступное водителю поле зрения. Перевести взгляд на решающий ориентир, сохранив стороны.'),
    'Т': ('Время и порядок', 'Поставить две метки события. Проиграть промежуток и остановиться в момент принятия решения.'),
    'Д': ('Разбор условий', 'Открывать по одному условию. На каждом шаге показать, какой вариант ещё возможен и почему.'),
    'М': ('Механика', 'Связать действие, изменение в узле и его наблюдаемый эффект. Указать условия модели.'),
    'Ж': ('Жест или поза', 'Показать верный ракурс и сторону тела, проверить с профильным специалистом. Исключить зеркальное отражение.'),
}


def review(q):
    tags = ['Сверка с ПДД']
    topics = ' '.join(q['topic'])
    if 'медицинской помощи' in topics:
        tags.append('Первая помощь')
    if 'Ответственность' in topics or 'КоАП' in q['comment']:
        tags.append('Правовая проверка')
    if 'Неисправности' in topics or 'техника управления' in topics:
        tags.append('Техническая проверка')
    if 'регулировщик' in (q['question'] + q['comment']).lower():
        tags.append('Положение рук')
    return tags


def compile_plan(tickets, index, records, pilot):
    # Reuse exactly the same image hashes, answer checks and variant IDs as publication.
    rows, _ = catalog.build(tickets, [], None)
    questions = {f"{t['number']}/{q['questionNumber']}": q for t in tickets for q in t['questions']}
    by_ref = {f"{r['ticket']}/{r['question']}": r for r in rows}
    if Counter(x['ref'] for x in records) != Counter(by_ref.keys()):
        raise ValueError('Plan must include each ticket position exactly once')
    if {r['questionId']: r['contentRevision'] for r in rows} != index:
        raise ValueError('The app index differs from RU/AB. Review changed sources before planning.')
    variants = defaultdict(list)
    for ref, r in by_ref.items():
        variants[r['sourceId']].append(ref)
    result, shots = [], set()
    for order, spec in enumerate(records, 1):
        ref = spec['ref']
        q, r = questions[ref], by_ref[ref]
        if any(spec[k] != r[k] for k in ('questionId', 'contentRevision')):
            raise ValueError(f'{ref}: changed question, image, position or variant. Review manually.')
        method, note = spec['method'], spec['shot'].strip()
        batch = int(spec['batch'])
        if method not in METHODS or not note or note in shots or batch < 1:
            raise ValueError(f'{ref}: check method, batch and distinct visual brief')
        if batch == 1 and not spec['check'].strip():
            raise ValueError(f'{ref}: pilot needs a comprehension check')
        shots.add(note)
        is_pilot = r['questionId'] in pilot
        if is_pilot and pilot[r['questionId']]['contentRevision'] != r['contentRevision']:
            raise ValueError(f'{ref}: pilot source changed')
        peers = [s for s in variants[r['sourceId']] if s != ref]
        tags = review(q)
        if peers:
            tags.append('Парный ID')
        result.append(dict(order=order, batch=batch, ref=ref, ticket=r['ticket'], n=r['question'],
                           id=r['questionId'], rev=r['contentRevision'], sourceId=r['sourceId'],
                           image=r['image'] if r['image'] != 'no_image' else None,
                           question=q['question'], topics=q['topic'], hint=q['comment'],
                           options=[a['text'] for a in q['answers']], answer=r['correctOption'],
                           method=METHODS[method][0],
                           direction=(('Нарисовать отдельный учебный пример. ' if not r['image'] or r['image'] == 'no_image' else '') + METHODS[method][1]),
                           shot=note, check=spec['check'], peers=peers, review=tags,
                           status='Эталон 9/14' if is_pilot else 'Замысел'))
    counts = Counter(x['batch'] for x in result)
    if (counts[1] != 20 or max(counts.values()) > 20 or
            list(counts) != list(range(1, len(counts)+1)) or
            any(a['batch'] > b['batch'] for a, b in zip(result, result[1:]))):
        raise ValueError('Invalid batch order or size')
    return result


def write_files(rows, out):
    out.mkdir(parents=True, exist_ok=True)
    with (out / 'production.csv').open('w', newline='', encoding='utf-8-sig') as f:
        w = csv.writer(f)
        w.writerow(['Очередь','Партия','Билет','Вопрос','Этап плана','Формат','Замысел','Проверка понимания',
                    'Проверки','Пара','Тема','Другие темы','Есть рисунок','Вопрос из базы','Номер ответа',
                    'Ответ из базы','Все варианты','Комментарий из базы','Иллюстрация','questionId','contentRevision'])
        for r in rows:
            # Positions have separate numeric columns to avoid spreadsheet date conversion.
            w.writerow([r['order'],r['batch'],r['ticket'],r['n'],r['status'],r['method'],r['shot'],r['check'],
                        ' · '.join(r['review']),', '.join('Б'+s.replace('/',' В') for s in r['peers']),
                        r['topics'][0],', '.join(r['topics'][1:]),'Да' if r['image'] else 'Нет',r['question'],
                        r['answer'],r['options'][r['answer']-1],
                        '\n'.join(f'{i}. {s}' for i,s in enumerate(r['options'],1)),r['hint'],r['image'],r['id'],r['rev']])
    images = catalog.COUNTRY/'images/questions_ab'
    data = dict(rows=rows, base=os.path.relpath(images.resolve(), out.resolve()))
    payload = json.dumps(data, ensure_ascii=False, separators=(',', ':')).replace('<', r'\u003c')
    template = (HERE/'production.html').read_text(encoding='utf-8')
    (out/'index.html').write_text(template.replace('/*DATA*/null', payload), encoding='utf-8')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, required=True)
    args = parser.parse_args()
    with PLAN.open(encoding='utf-8') as f:
        records = list(csv.DictReader(f, delimiter='\t'))
    def read(path):
        return json.loads(path.read_text(encoding='utf-8'))
    rows = compile_plan(read(catalog.COUNTRY/'questions/questions_ab.json')['tickets'],
                        read(catalog.APP/'assets/videos/question_hints/ab.index.json'), records,
                        catalog.index_by_id(read(HERE/'pilot.json')))
    write_files(rows, args.out)
    print(len(rows), 'questions,', len({r['batch'] for r in rows}), 'batches')
    print(Counter(tag for r in rows for tag in r['review']))
    print(Counter(r['method'] for r in rows if not r['image']))


if __name__ == '__main__':
    main()
