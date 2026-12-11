// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {BridgeToken} from "./BridgeToken.sol";

contract Bridge {
    BridgeToken public token;

    address public relayer;

    uint256 public nextTransferId = 1;

    mapping(uint256 => bool) public processedTransfers;

    event TokensBurned(address indexed user, uint256 amount, uint256 transferId);
    event TokensMinted(address indexed user, uint256 amount, uint256 transferId);

    constructor(address _token, address _relayer) {
        token = BridgeToken(_token);
        relayer = _relayer;
    }

    function burnTokens(uint256 amount) external returns (uint256 transferId) {
        require(amount > 0, "amount is zero");

        token.transferFrom(msg.sender, address(this), amount);
        token.burn(amount);

        transferId = nextTransferId;
        nextTransferId++;

        emit TokensBurned(msg.sender, amount, transferId);
    }

    function mintTokens(address user, uint256 amount, uint256 transferId) external {
        require(msg.sender == relayer, "only relayer");
        require(!processedTransfers[transferId], "transfer already processed");

        processedTransfers[transferId] = true;
        token.mint(user, amount);

        emit TokensMinted(user, amount, transferId);
    }
}
