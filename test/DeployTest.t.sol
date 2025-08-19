// SPDX-License-Identifier: MIT
pragma solidity =0.5.16;

import "../script/DeployAndTest.s.sol";

/**
 * @title Uniswap V2 部署测试
 * @dev 测试部署脚本的功能
 */
contract DeployTest {
    DeployAndTestScript public deployScript;
    address public constant TEST_FEE_TO_SETTER = address(0x1234567890123456789012345678901234567890);
    
    /**
     * @dev 设置测试环境
     */
    function setUp() public {
        deployScript = new DeployAndTestScript();
    }
    
    /**
     * @dev 测试完整部署流程
     */
    function testDeployAll() public {
        // 执行部署
        deployScript.deployAll(TEST_FEE_TO_SETTER);
        
        // 获取部署信息
        (
            address factoryAddress,
            address tokenAAddress,
            address tokenBAddress,
            address pairAddress,
            bytes32 initCodeHash,
            bool addressVerified
        ) = deployScript.getDeploymentInfo();
        
        // 验证部署结果
        require(factoryAddress != address(0), "Factory not deployed");
        require(tokenAAddress != address(0), "TokenA not deployed");
        require(tokenBAddress != address(0), "TokenB not deployed");
        require(pairAddress != address(0), "Pair not created");
        require(initCodeHash != bytes32(0), "InitCodeHash not calculated");
        require(addressVerified, "Pair address verification failed");
    }
    
    /**
     * @dev 测试工厂合约信息
     */
    function testFactoryInfo() public {
        // 先部署
        deployScript.deployAll(TEST_FEE_TO_SETTER);
        
        // 获取工厂信息
        (
            address factoryAddress,
            address feeTo,
            address feeToSetter,
            uint allPairsLength
        ) = deployScript.getFactoryInfo();
        
        // 验证工厂信息
        require(factoryAddress != address(0), "Factory address is zero");
        require(feeTo == address(0), "FeeTo should be zero initially");
        require(feeToSetter == TEST_FEE_TO_SETTER, "FeeToSetter mismatch");
        require(allPairsLength == 1, "Should have exactly one pair");
    }
    
    /**
     * @dev 测试 init_code_hash 计算
     */
    function testInitCodeHash() public {
        bytes32 initCodeHash = deployScript.getInitCodeHash();
        require(initCodeHash != bytes32(0), "InitCodeHash should not be zero");
        
        // 验证哈希值的一致性
        bytes32 secondHash = deployScript.getInitCodeHash();
        require(initCodeHash == secondHash, "InitCodeHash should be consistent");
    }
    
    /**
     * @dev 测试交易对地址计算
     */
    function testPairAddressCalculation() public {
        // 先部署
        deployScript.deployAll(TEST_FEE_TO_SETTER);
        
        // 获取代币地址
        (, address tokenAAddress, address tokenBAddress, address actualPair,,) = deployScript.getDeploymentInfo();
        
        // 计算交易对地址
        address calculatedPair = deployScript.calculatePairAddress(tokenAAddress, tokenBAddress);
        
        // 验证地址匹配
        require(calculatedPair == actualPair, "Calculated pair address mismatch");
        
        // 测试反向计算（tokenB, tokenA）
        address calculatedPairReverse = deployScript.calculatePairAddress(tokenBAddress, tokenAAddress);
        require(calculatedPairReverse == actualPair, "Reverse calculation should give same result");
    }
    
    /**
     * @dev 运行所有测试
     */
    function runAllTests() public {
        setUp();
        testInitCodeHash();
        
        setUp();
        testDeployAll();
        
        setUp();
        testFactoryInfo();
        
        setUp();
        testPairAddressCalculation();
    }
}