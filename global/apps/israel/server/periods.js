const calendar = new Intl.DateTimeFormat('sv-SE', {
  timeZone:'Asia/Jerusalem', year:'numeric', month:'2-digit', day:'2-digit',
  hour:'2-digit',minute:'2-digit',second:'2-digit',hourCycle:'h23',
});
const dateAt = ms => Object.fromEntries(calendar.formatToParts(ms).map(p=>[p.type,Number(p.value)]));
function wallTime(ms) {
  const d = dateAt(ms);
  return Date.UTC(d.year,d.month-1,d.day,d.hour,d.minute,d.second);
}
function midnight(local) {
  const estimate = local - (wallTime(local)-local);
  return new Date(estimate + local - wallTime(estimate)).toISOString();
}

export function periods(now) {
  const date = new Date(wallTime(now));
  const day = date.toISOString().slice(0,10);
  const season = day.slice(0,7);
  const seasonEndsAt = midnight(Date.UTC(date.getUTCFullYear(),date.getUTCMonth()+1,1));
  date.setUTCHours(0,0,0,0);
  date.setUTCDate(date.getUTCDate() - (date.getUTCDay()+6)%7);
  const week = date.toISOString().slice(0,10);
  const weekEndsAt = midnight(date.getTime()+7*86400000);
  return {day,week,weekEndsAt,season,seasonEndsAt};
}

// Walk calendar days in Jerusalem so a DST transition never repeats or skips a date.
export function analyticsRange(now, days) {
  const today = Date.parse(periods(now).day + 'T00:00:00Z');
  const first = today - (days - 1) * 86400000;
  return {
    start: Date.parse(midnight(first)),
    keys: Array.from({length:days}, (_, i) => new Date(first + i * 86400000).toISOString().slice(0,10)),
  };
}

// Keep a 22:00 local cutoff even when a reporting day lasts 23 or 25 hours.
export function reportRange(now) {
  const date = new Date(wallTime(now));
  if (date.getUTCHours() !== 22) return null;
  date.setUTCHours(22,0,0,0);
  return Array.from({length:8}, (_,i) => Date.parse(midnight(date.getTime() - (7-i)*86400000)));
}
