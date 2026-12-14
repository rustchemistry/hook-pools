import { ScheduleCleared, ScheduleSet } from '../generated/SessionRegistry/SessionRegistry';
import { Schedule } from '../generated/schema';

export function handleScheduleSet(event: ScheduleSet): void {
  let s = Schedule.load(event.params.token);
  if (s == null) s = new Schedule(event.params.token);
  s.open = event.params.open.toI32();
  s.close = event.params.close.toI32();
  s.utcOffset = event.params.utcOffset;
  s.days = event.params.days_;
  s.active = true;
  s.updatedAtBlock = event.block.number;
  s.save();
}

export function handleScheduleCleared(event: ScheduleCleared): void {
  const s = Schedule.load(event.params.token);
  if (s == null) return;
  s.active = false;
  s.updatedAtBlock = event.block.number;
  s.save();
}
