// SPDX-License-Identifier: MIT
pragma solidity =0.5.16;

import "../contracts/UniswapV2Factory.sol";
import "../contracts/UniswapV2Pair.sol";

/**
 * @title Uniswap V2 部署脚本
 * @dev 用于部署 Uniswap V2 核心合约的 Foundry 脚本
 */
contract DeployScript {
    UniswapV2Factory public factory;
    
    /**
     * @dev 部署函数
     * @param feeToSetter 费用设置者地址
     */
    function deploy(address feeToSetter) public {
        // 部署工厂合约
        factory = new UniswapV2Factory(feeToSetter);
    }
    
    /**
     * @dev 获取工厂合约地址
     */
    function getFactoryAddress() public view returns (address) {
        return address(factory);
    }
    
    /**
     * @dev 创建交易对
     * @param tokenA 代币A地址
     * @param tokenB 代币B地址
     */
    function createPair(address tokenA, address tokenB) public returns (address pair) {
        require(address(factory) != address(0), "Factory not deployed");
        return factory.createPair(tokenA, tokenB);
    }
    
    /**
     * @dev 获取交易对地址
     * @param tokenA 代币A地址
     * @param tokenB 代币B地址
     */
    function getPair(address tokenA, address tokenB) public view returns (address) {
        require(address(factory) != address(0), "Factory not deployed");
        return factory.getPair(tokenA, tokenB);
    }
    
    /**
     * @dev 获取所有交易对数量
     */
    function allPairsLength() public view returns (uint) {
        require(address(factory) != address(0), "Factory not deployed");
        return factory.allPairsLength();
    }
}