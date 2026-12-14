import { BigInt } from '@graphprotocol/graph-ts';
import { FeedSet } from '../generated/OracleRegistry/OracleRegistry';
import { Feed, FeedChange } from '../generated/schema';

export function handleFeedSet(event: FeedSet): void {
  let feed = Feed.load(event.params.token);
  if (feed == null) feed = new Feed(event.params.token);
  feed.aggregator = event.params.aggregator;
  feed.maxAge = BigInt.fromU32(event.params.maxAge);
  feed.updatedAtBlock = event.block.number;
  feed.save();

  const change = new FeedChange(event.transaction.hash.concatI32(event.logIndex.toI32()));
  change.feed = feed.id;
  change.aggregator = event.params.aggregator;
  change.maxAge = feed.maxAge;
  change.block = event.block.number;
  change.timestamp = event.block.timestamp;
  change.tx = event.transaction.hash;
  change.save();
}
