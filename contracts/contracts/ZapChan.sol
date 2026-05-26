// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
// ZapChan — USDC payment channels
contract ZapChan {
    address public owner;
    struct Channel {
        address sender; address receiver;
        uint256 balance; uint256 expiry; bool open;
    }
    Channel[] public channels;
    mapping(address => uint256[]) public myChannels;
    event Opened(uint256 indexed id, address sender, address receiver, uint256 balance, uint256 expiry);
    event Closed(uint256 indexed id, uint256 toReceiver, uint256 toSender);
    event Reclaimed(uint256 indexed id, uint256 amount);
    constructor() { owner = msg.sender; }
    function open(address receiver, uint256 duration) external payable returns (uint256) {
        require(msg.value > 0, "Zero balance");
        require(receiver != msg.sender, "Self-channel not allowed");
        channels.push(Channel(msg.sender, receiver, msg.value, block.timestamp + duration, true));
        uint256 id = channels.length - 1;
        myChannels[msg.sender].push(id);
        myChannels[receiver].push(id);
        emit Opened(id, msg.sender, receiver, msg.value, block.timestamp + duration);
        return id;
    }
    function close(uint256 chanId, uint256 toReceiver) external {
        Channel storage c = channels[chanId];
        require(c.open, "Already closed");
        require(c.balance >= toReceiver, "Exceeds balance");
        require(msg.sender == c.sender || msg.sender == c.receiver, "Not participant");
        c.open = false;
        uint256 toSender = c.balance - toReceiver;
        if (toReceiver > 0) payable(c.receiver).transfer(toReceiver);
        if (toSender   > 0) payable(c.sender).transfer(toSender);
        emit Closed(chanId, toReceiver, toSender);
    }
    function reclaim(uint256 chanId) external {
        Channel storage c = channels[chanId];
        require(c.open, "Already closed");
        require(block.timestamp >= c.expiry, "Not expired");
        require(msg.sender == c.sender, "Not sender");
        c.open = false;
        payable(c.sender).transfer(c.balance);
        emit Reclaimed(chanId, c.balance);
    }
    function chanCount() external view returns (uint256) { return channels.length; }
    function getMyChannels(address user) external view returns (uint256[] memory) { return myChannels[user]; }
}