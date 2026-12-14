#!/usr/bin/env node
import { fee, hours, quote } from './commands.ts';

const [cmd, ...args] = process.argv.slice(2);

const usage = `usage:
  hook quote <IN> <OUT> <amount>
  hook fee <deviationBps> <sell|buy> <open|closed>
  hook hours nyse`;

try {
  if (cmd === 'quote' && args.length === 3) await quote(args[0], args[1], args[2]);
  else if (cmd === 'fee' && args.length === 3) fee(args[0], args[1], args[2]);
  else if (cmd === 'hours' && args.length === 1) hours(args[0]);
  else {
    console.log(usage);
    process.exitCode = cmd ? 1 : 0;
  }
} catch (e) {
  console.error(e instanceof Error ? e.message : e);
  process.exitCode = 1;
}
