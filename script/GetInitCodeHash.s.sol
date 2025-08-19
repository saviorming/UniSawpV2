// SPDX-License-Identifier: MIT
pragma solidity =0.5.16;

import "../contracts/UniswapV2Pair.sol";

/**
 * @title 获取 Init Code Hash 脚本
 * @dev 专门用于计算和输出 UniswapV2Pair 的 init_code_hash
 */
contract GetInitCodeHashScript {
    
    /**
     * @dev 计算并返回 UniswapV2Pair 合约的 init_code_hash
     * @return initCodeHash 初始化代码哈希值
     */
    function getInitCodeHash() public pure returns (bytes32 initCodeHash) {
        initCodeHash = keccak256(abi.encodePacked(type(UniswapV2Pair).creationCode));
    }
    
    /**
     * @dev 运行脚本并输出结果
     */
    function run() public pure returns (bytes32) {
        bytes32 hash = getInitCodeHash();
        return hash;
    }
}