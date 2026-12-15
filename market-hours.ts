// Prints NYSE open/closed for each hour of the coming week, in UTC.
import { isOpen, NYSE_WINTER } from '@hookpools/sdk';

const start = Math.floor(Date.now() / 3_600_000) * 3600;
for (let h = 0; h < 7 * 24; h += 1) {
  const t = start + h * 3600;
  if (h % 24 === 0) process.stdout.write(`\n${new Date(t * 1000).toISOString().slice(0, 10)} `);
  process.stdout.write(isOpen(NYSE_WINTER, t) ? '█' : '·');
}
console.log();
