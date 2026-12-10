export const oracleRegistryAbi = [
  {
    type: 'function',
    name: 'tryPriceUsd',
    stateMutability: 'view',
    inputs: [{ name: 'token', type: 'address' }],
    outputs: [
      { name: 'status', type: 'uint8' },
      { name: 'price', type: 'uint256' },
      { name: 'updatedAt', type: 'uint256' },
    ],
  },
  {
    type: 'function',
    name: 'feeds',
    stateMutability: 'view',
    inputs: [{ name: 'token', type: 'address' }],
    outputs: [
      { name: 'aggregator', type: 'address' },
      { name: 'maxAge', type: 'uint32' },
      { name: 'decimals', type: 'uint8' },
    ],
  },
  {
    type: 'function',
    name: 'rate',
    stateMutability: 'view',
    inputs: [{ name: 'base', type: 'address' }, { name: 'quote', type: 'address' }],
    outputs: [{ type: 'uint256' }],
  },
  {
    type: 'event',
    name: 'FeedSet',
    inputs: [
      { name: 'token', type: 'address', indexed: true },
      { name: 'aggregator', type: 'address', indexed: false },
      { name: 'maxAge', type: 'uint32', indexed: false },
    ],
  },
] as const;
