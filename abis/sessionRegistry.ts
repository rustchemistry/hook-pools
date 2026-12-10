export const sessionRegistryAbi = [
  {
    type: 'function',
    name: 'schedules',
    stateMutability: 'view',
    inputs: [{ name: 'token', type: 'address' }],
    outputs: [
      { name: 'open', type: 'uint32' },
      { name: 'close', type: 'uint32' },
      { name: 'utcOffset', type: 'int32' },
      { name: 'days_', type: 'uint8' },
      { name: 'set', type: 'bool' },
    ],
  },
  {
    type: 'function',
    name: 'isOpenNow',
    stateMutability: 'view',
    inputs: [{ name: 'token', type: 'address' }],
    outputs: [{ type: 'bool' }],
  },
  {
    type: 'event',
    name: 'ScheduleSet',
    inputs: [
      { name: 'token', type: 'address', indexed: true },
      { name: 'open', type: 'uint32', indexed: false },
      { name: 'close', type: 'uint32', indexed: false },
      { name: 'utcOffset', type: 'int32', indexed: false },
      { name: 'days_', type: 'uint8', indexed: false },
    ],
  },
  {
    type: 'event',
    name: 'ScheduleCleared',
    inputs: [{ name: 'token', type: 'address', indexed: true }],
  },
] as const;
