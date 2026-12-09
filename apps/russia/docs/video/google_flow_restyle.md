# Стилизация 3D-разборов через Google Flow (Omni Flash 1.2)

Правила переноса готового 3D-разбора ПДД (из Blender) в фотореалистичный live-action через **Google Flow → Video → Omni Flash 1.2**.

## Порядок работы

1. Разбить исходный 3D-ролик на отдельные монтажные планы (шоты) по склейкам.
2. Для коротких планов (< 3 с) в Flow выставлять длительность **3 секунды** и в конце промпта указывать заморозку последнего кадра (`From <T> seconds onward, keep the last pose and framing frozen until the clip ends.`), затем обрезать результат точно по таймингу исходного клипа.
3. Все планы генерировать в едином освещении и окружении (один и тот же тихий перекрёсток, одинаковые машины, ясный дневной свет, сухая текстура асфальта).
4. После стилизации собрать планы обратно под исходную звуковую дорожку и проверить сохранение всех ПДД-условий (знаки, разметка, поворотники, приоритет).

## Шаблон промпта (на английском)

```text
Restyle the uploaded clip as photorealistic live-action footage of the same quiet [intersection type] in a small Russian city.
Use clear afternoon daylight, warm sunlit façades, cool natural shadows and fine dry asphalt texture.
Keep the [camera angle and motion: e.g. wide elevated street view / driver-eye POV / straight-down 90-degree overhead view] and its exact pace.
[Describe each vehicle's color, body type, position, indicator blinks and wheel rotation.]
Match the source framing and action timing in 16:9.
Keep [signalization / priority signs / markings] exactly as in the reference.
Retain the fixed lower-right title "Билет <N> · Вопрос <M>" and the original soundtrack.
[For clips shorter than 3s:] From <X.XXX> seconds onward, keep the last pose and framing frozen until the clip ends.
```
