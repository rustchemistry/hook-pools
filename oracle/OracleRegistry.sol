// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Owned} from "solmate/src/auth/Owned.sol";

/// Minimal Chainlink aggregator interface (only what the registry reads).
interface IAggregatorV3 {
    function decimals() external view returns (uint8);
    function latestRoundData()
        external
        view
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound);
}

/// @title OracleRegistry
/// @notice Maps a token to a USD price feed and a maximum price age.
/// @dev Prices are returned with 18 decimals. A price older than maxAge is treated as unusable:
///      the guard should pause rather than trade against it. `tryPriceUsd` never reverts so the
///      hook can decide what "unusable" means; `priceUsd` reverts with the reason.
contract OracleRegistry is Owned {
    struct Feed {
        IAggregatorV3 aggregator;
        uint32 maxAge; // seconds
        uint8 decimals;
    }

    enum Status {
        Ok,
        NotSet,
        BadAnswer,
        Stale,
        FromFuture
    }

    error FeedNotSet(address token);
    error PriceUnusable(address token, Status status);
    error InvalidMaxAge();

    event FeedSet(address indexed token, address aggregator, uint32 maxAge);

    mapping(address token => Feed) public feeds;

    constructor(address owner_) Owned(owner_) {}

    function setFeed(address token, IAggregatorV3 aggregator, uint32 maxAge) external onlyOwner {
        if (maxAge == 0) revert InvalidMaxAge();
        uint8 dec = aggregator.decimals();
        feeds[token] = Feed(aggregator, maxAge, dec);
        emit FeedSet(token, address(aggregator), maxAge);
    }

    /// @notice USD price with 18 decimals, or a status explaining why there isn't a usable one.
    function tryPriceUsd(address token) public view returns (Status status, uint256 price, uint256 updatedAt) {
        Feed memory f = feeds[token];
        if (address(f.aggregator) == address(0)) return (Status.NotSet, 0, 0);

        (, int256 answer,, uint256 ts,) = f.aggregator.latestRoundData();
        if (answer <= 0 || ts == 0) return (Status.BadAnswer, 0, ts);
        if (ts > block.timestamp) return (Status.FromFuture, 0, ts);
        if (block.timestamp - ts > f.maxAge) return (Status.Stale, 0, ts);

        price = f.decimals <= 18
            ? uint256(answer) * 10 ** (18 - f.decimals)
            : uint256(answer) / 10 ** (f.decimals - 18);
        // A positive answer can still round to zero when the feed has more than 18 decimals.
        if (price == 0) return (Status.BadAnswer, 0, ts);
        return (Status.Ok, price, ts);
    }

    function priceUsd(address token) public view returns (uint256 price) {
        Status s;
        (s, price,) = tryPriceUsd(token);
        if (s != Status.Ok) revert PriceUnusable(token, s);
    }

    /// @notice Price of `base` in units of `quote`, 18 decimals. Both legs must be usable.
    function rate(address base, address quote) external view returns (uint256) {
        return (priceUsd(base) * 1e18) / priceUsd(quote);
    }
}
