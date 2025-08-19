// SPDX-License-Identifier: MIT
pragma solidity =0.5.16;

import "../contracts/UniswapV2Factory.sol";
import "../contracts/UniswapV2Pair.sol";
import "../contracts/TestToken.sol";

/**
 * @title Uniswap V2 完整部署和测试脚本
 * @dev 部署工厂合约、测试代币，创建交易对，并获取 init_code_hash
 */
contract DeployAndTestScript {
    UniswapV2Factory public factory;
    TestToken public tokenA;
    TestToken public tokenB;
    address public pair;
    
    // 事件
    event FactoryDeployed(address factory);
    event TokensDeployed(address tokenA, address tokenB);
    event PairCreated(address pair);
    event InitCodeHashCalculated(bytes32 initCodeHash);
    
    /**
     * @dev 完整部署流程
     * @param feeToSetter 费用设置者地址
     */
    function deployAll(address feeToSetter) public {
        // 1. 部署工厂合约
        factory = new UniswapV2Factory(feeToSetter);
        emit FactoryDeployed(address(factory));
        
        // 2. 部署测试代币
        tokenA = new TestToken(1000000 * 10**18); // 100万个代币
        tokenB = new TestToken(1000000 * 10**18); // 100万个代币
        emit TokensDeployed(address(tokenA), address(tokenB));
        
        // 3. 创建交易对
        pair = factory.createPair(address(tokenA), address(tokenB));
        emit PairCreated(pair);
        
        // 4. 计算并输出 init_code_hash
        bytes32 initCodeHash = getInitCodeHash();
        emit InitCodeHashCalculated(initCodeHash);
    }
    
    /**
     * @dev 获取 UniswapV2Pair 合约的 init_code_hash
     * @return initCodeHash 初始化代码哈希值
     * 
     * 这个哈希值用于周边合约中的 pairFor 函数
     * 用于在不调用工厂合约的情况下计算交易对地址
     */
    function getInitCodeHash() public pure returns (bytes32) {
        return keccak256(abi.encodePacked(type(UniswapV2Pair).creationCode));
    }
    
    /**
     * @dev 计算交易对地址（模拟周边合约的 pairFor 函数）
     * @param tokenA 代币A地址
     * @param tokenB 代币B地址
     * @return pairAddress 计算出的交易对地址
     */
    function calculatePairAddress(address tokenA, address tokenB) public view returns (address pairAddress) {
        require(address(factory) != address(0), "Factory not deployed");
        
        // 确保 tokenA < tokenB
        (address token0, address token1) = tokenA < tokenB ? (tokenA, tokenB) : (tokenB, tokenA);
        
        // 使用 CREATE2 计算地址
        pairAddress = address(uint(keccak256(abi.encodePacked(
            hex'ff',
            address(factory),
            keccak256(abi.encodePacked(token0, token1)),
            getInitCodeHash()
        ))));
    }
    
    /**
     * @dev 验证计算的地址是否正确
     */
    function verifyPairAddress() public view returns (bool) {
        require(address(tokenA) != address(0) && address(tokenB) != address(0), "Tokens not deployed");
        require(pair != address(0), "Pair not created");
        
        address calculatedPair = calculatePairAddress(address(tokenA), address(tokenB));
        return calculatedPair == pair;
    }
    
    /**
     * @dev 获取部署信息
     */
    function getDeploymentInfo() public view returns (
        address factoryAddress,
        address tokenAAddress,
        address tokenBAddress,
        address pairAddress,
        bytes32 initCodeHash,
        bool addressVerified
    ) {
        factoryAddress = address(factory);
        tokenAAddress = address(tokenA);
        tokenBAddress = address(tokenB);
        pairAddress = pair;
        initCodeHash = getInitCodeHash();
        
        if (tokenAAddress != address(0) && tokenBAddress != address(0) && pairAddress != address(0)) {
            addressVerified = verifyPairAddress();
        } else {
            addressVerified = false;
        }
    }
    
    /**
     * @dev 获取工厂合约信息
     */
    function getFactoryInfo() public view returns (
        address factoryAddress,
        address feeTo,
        address feeToSetter,
        uint allPairsLength
    ) {
        require(address(factory) != address(0), "Factory not deployed");
        
        factoryAddress = address(factory);
        feeTo = factory.feeTo();
        feeToSetter = factory.feeToSetter();
        allPairsLength = factory.allPairsLength();
    }
}