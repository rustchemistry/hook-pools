const poolKey = {
  name: 'key',
  type: 'tuple',
  components: [
    { name: 'currency0', type: 'address' },
    { name: 'currency1', type: 'address' },
    { name: 'fee', type: 'uint24' },
    { name: 'tickSpacing', type: 'int24' },
    { name: 'hooks', type: 'address' },
  ],
} as const;

export const oracleGuardHookAbi = [
  { type: 'function', name: 'maxDeviationBps', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint256' }] },
  { type: 'function', name: 'baseFee', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint24' }] },
  { type: 'function', name: 'feeSlopeBps', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint24' }] },
  { type: 'function', name: 'maxFee', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint24' }] },
  { type: 'function', name: 'closedFeeMultiplierBps', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint24' }] },
  { type: 'function', name: 'closedMaxMoveBps', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint256' }] },
  { type: 'function', name: 'deviationBps', stateMutability: 'view', inputs: [poolKey], outputs: [{ type: 'int256' }] },
  { type: 'function', name: 'marketOpen', stateMutability: 'view', inputs: [poolKey], outputs: [{ type: 'bool' }] },
  { type: 'function', name: 'oracleSqrtPriceX96', stateMutability: 'view', inputs: [poolKey], outputs: [{ type: 'uint160' }] },
  {
    type: 'function',
    name: 'swapFee',
    stateMutability: 'view',
    inputs: [
      { name: 'dev', type: 'int256' },
      { name: 'zeroForOne', type: 'bool' },
      { name: 'open', type: 'bool' },
    ],
    outputs: [{ type: 'uint24' }],
  },
  { type: 'error', name: 'DeviationTooHigh', inputs: [{ name: 'beforeBps', type: 'int256' }, { name: 'afterBps', type: 'int256' }] },
  { type: 'error', name: 'TradeTooLargeWhileClosed', inputs: [{ name: 'moveBps', type: 'uint256' }] },
  { type: 'error', name: 'OracleUnavailable', inputs: [{ name: 'token', type: 'address' }, { name: 'status', type: 'uint8' }] },
  { type: 'error', name: 'StartPriceFarFromOracle', inputs: [{ name: 'deviationBps', type: 'int256' }] },
] as const;
