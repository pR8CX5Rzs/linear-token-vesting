// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Minimal ERC20 transfer surface used by the vesting ledger.
interface IERC20 {
    /// @notice Moves tokens to a recipient.
    function transfer(address to, uint256 amount) external returns (bool);

    /// @notice Returns the token balance of an account.
    function balanceOf(address account) external view returns (uint256);
}

/// @title Linear token vesting ledger with cliff and revoke controls.
/// @notice Schedules vest linearly from start to start + duration after a cliff timestamp.
contract LinearTokenVesting {
    struct Schedule {
        uint256 total;
        uint256 released;
        uint64 start;
        uint64 cliff;
        uint64 duration;
        uint64 revokedAt;
        bool revoked;
    }

    IERC20 public immutable token;
    address public immutable owner;
    mapping(address => Schedule) private _schedules;

    event ScheduleCreated(
        address indexed beneficiary,
        uint256 total,
        uint64 start,
        uint64 cliff,
        uint64 duration
    );
    event Released(address indexed beneficiary, uint256 amount, uint256 timestamp);
    event BatchReleased(address indexed operator, uint256 count, uint256 totalAmount);
    event Revoked(address indexed beneficiary, uint256 unvestedReturned, uint256 timestamp);

    error NotOwner();
    error ZeroAddress();
    error ZeroAmount();
    error InvalidSchedule();
    error ScheduleExists();
    error NoSchedule();
    error NothingToRelease();
    error AlreadyRevoked();
    error TransferFailed();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    /// @notice Deploys the ledger for one token.
    /// @param token_ Token contract used for releases and revokes.
    constructor(address token_) {
        if (token_ == address(0)) revert ZeroAddress();
        token = IERC20(token_);
        owner = msg.sender;
    }

    /// @notice Creates a linear schedule for a beneficiary.
    /// @dev Cliff must sit between start and start + duration.
    function createSchedule(
        address beneficiary,
        uint256 total,
        uint64 start,
        uint64 cliff,
        uint64 duration
    ) external onlyOwner {
        if (beneficiary == address(0)) revert ZeroAddress();
        if (total == 0) revert ZeroAmount();
        if (duration == 0) revert InvalidSchedule();
        if (uint256(cliff) < uint256(start)) revert InvalidSchedule();
        if (uint256(cliff) > uint256(start) + uint256(duration)) revert InvalidSchedule();
        if (_schedules[beneficiary].total != 0) revert ScheduleExists();

        _schedules[beneficiary] = Schedule({
            total: total,
            released: 0,
            start: start,
            cliff: cliff,
            duration: duration,
            revokedAt: 0,
            revoked: false
        });
        emit ScheduleCreated(beneficiary, total, start, cliff, duration);
    }

    /// @notice Returns the vested token amount for a beneficiary.
    function vested(address beneficiary) public view returns (uint256) {
        Schedule storage schedule = _schedules[beneficiary];
        if (schedule.total == 0) return 0;

        uint256 effective = schedule.revoked ? uint256(schedule.revokedAt) : block.timestamp;
        if (effective < uint256(schedule.cliff)) return 0;

        uint256 elapsed = effective - uint256(schedule.start);
        if (elapsed >= uint256(schedule.duration)) return schedule.total;
        return (schedule.total * elapsed) / uint256(schedule.duration);
    }

    /// @notice Returns the amount currently available to release.
    function releasable(address beneficiary) public view returns (uint256) {
        uint256 vestedAmount = vested(beneficiary);
        uint256 releasedAmount = _schedules[beneficiary].released;
        return vestedAmount > releasedAmount ? vestedAmount - releasedAmount : 0;
    }

    /// @notice Releases the caller's vested tokens.
    function release() external returns (uint256) {
        return _release(msg.sender);
    }

    /// @notice Releases vested tokens for several beneficiaries.
    /// @dev Reverts if any address has no schedule or nothing to release.
    function releaseMany(address[] calldata beneficiaries) external returns (uint256 total) {
        uint256 count = beneficiaries.length;
        for (uint256 i = 0; i < count; i++) {
            total += _release(beneficiaries[i]);
        }
        emit BatchReleased(msg.sender, count, total);
    }

    /// @notice Revokes a schedule and returns unvested tokens to the owner.
    function revoke(address beneficiary) external onlyOwner {
        Schedule storage schedule = _schedules[beneficiary];
        if (schedule.total == 0) revert NoSchedule();
        if (schedule.revoked) revert AlreadyRevoked();

        uint256 vestedNow = vested(beneficiary);
        uint256 unvested = schedule.total - vestedNow;
        schedule.revoked = true;
        schedule.revokedAt = uint64(block.timestamp);

        if (unvested > 0) {
            if (!token.transfer(owner, unvested)) revert TransferFailed();
        }
        emit Revoked(beneficiary, unvested, block.timestamp);
    }

    /// @notice Returns vesting totals for several beneficiaries.
    function vestedMany(address[] calldata beneficiaries)
        external
        view
        returns (uint256[] memory amounts)
    {
        amounts = new uint256[](beneficiaries.length);
        for (uint256 i = 0; i < beneficiaries.length; i++) {
            amounts[i] = vested(beneficiaries[i]);
        }
    }

    /// @notice Returns the stored schedule fields for a beneficiary.
    function scheduleOf(address beneficiary)
        external
        view
        returns (
            uint256 total,
            uint256 released,
            uint64 start,
            uint64 cliff,
            uint64 duration,
            uint64 revokedAt,
            bool revoked
        )
    {
        Schedule storage schedule = _schedules[beneficiary];
        return (
            schedule.total,
            schedule.released,
            schedule.start,
            schedule.cliff,
            schedule.duration,
            schedule.revokedAt,
            schedule.revoked
        );
    }

    /// @notice Returns the token balance held by the ledger.
    function contractBalance() external view returns (uint256) {
        return token.balanceOf(address(this));
    }

    function _release(address beneficiary) internal returns (uint256 amount) {
        Schedule storage schedule = _schedules[beneficiary];
        if (schedule.total == 0) revert NoSchedule();

        uint256 vestedNow = vested(beneficiary);
        if (vestedNow <= schedule.released) revert NothingToRelease();

        amount = vestedNow - schedule.released;
        schedule.released += amount;
        if (!token.transfer(beneficiary, amount)) revert TransferFailed();
        emit Released(beneficiary, amount, block.timestamp);
    }
}
