pragma solidity >=0.5.0;

/**
 * @title IUniswapV2Factory
 * @dev Uniswap V2 工厂合约接口
 * 
 * 工厂合约负责创建和管理所有的交易对，主要功能包括：
 * 1. 创建新的交易对
 * 2. 查询已存在的交易对
 * 3. 管理协议费用设置
 * 4. 维护所有交易对的注册表
 */
interface IUniswapV2Factory {
    // 交易对创建事件：当新交易对被创建时触发
    event PairCreated(address indexed token0, address indexed token1, address pair, uint);

    // 获取协议费用接收地址
    function feeTo() external view returns (address);
    // 获取有权设置协议费用接收地址的管理员地址
    function feeToSetter() external view returns (address);

    // 根据两个代币地址获取对应的交易对地址
    function getPair(address tokenA, address tokenB) external view returns (address pair);
    // 根据索引获取交易对地址
    function allPairs(uint) external view returns (address pair);
    // 获取已创建的交易对总数
    function allPairsLength() external view returns (uint);

    // 为两个代币创建新的交易对
    function createPair(address tokenA, address tokenB) external returns (address pair);

    // 设置协议费用接收地址（仅限管理员）
    function setFeeTo(address) external;
    // 设置协议费用管理员地址（仅限当前管理员）
    function setFeeToSetter(address) external;
}
