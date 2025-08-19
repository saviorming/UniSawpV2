pragma solidity =0.5.16;

import './interfaces/IUniswapV2Factory.sol';
import './UniswapV2Pair.sol';

/**
 * @title UniswapV2Factory
 * @dev Uniswap V2 工厂合约，负责创建和管理交易对
 * 这是 Uniswap V2 协议的核心合约之一，用于创建新的流动性池（交易对）
 */
contract UniswapV2Factory is IUniswapV2Factory {
    // 协议费用接收地址，如果设置了该地址，将收取 0.05% 的协议费用
    address public feeTo;
    // 有权设置 feeTo 地址的管理员地址
    address public feeToSetter;

    // 双重映射：token0 => token1 => pair地址，用于快速查找交易对
    mapping(address => mapping(address => address)) public getPair;
    // 存储所有已创建交易对地址的数组
    address[] public allPairs;

    // 创建新交易对时触发的事件
    event PairCreated(address indexed token0, address indexed token1, address pair, uint);

    /**
     * @dev 构造函数，初始化工厂合约
     * @param _feeToSetter 有权设置协议费用接收地址的管理员地址
     */
    constructor(address _feeToSetter) public {
        feeToSetter = _feeToSetter;
    }

    /**
     * @dev 获取已创建的交易对总数
     * @return 交易对总数
     */
    function allPairsLength() external view returns (uint) {
        return allPairs.length;
    }

    /**
     * @dev 创建新的交易对
     * @param tokenA 第一个代币地址
     * @param tokenB 第二个代币地址
     * @return pair 新创建的交易对合约地址
     * 
     * 该函数使用 CREATE2 操作码确保交易对地址的确定性，
     * 相同的代币对总是会产生相同的合约地址
     */
    function createPair(address tokenA, address tokenB) external returns (address pair) {
        // 确保两个代币地址不相同
        require(tokenA != tokenB, 'UniswapV2: IDENTICAL_ADDRESSES');
        // 按地址大小排序，确保 token0 < token1，保证确定性
        (address token0, address token1) = tokenA < tokenB ? (tokenA, tokenB) : (tokenB, tokenA);
        // 确保 token0 不是零地址
        require(token0 != address(0), 'UniswapV2: ZERO_ADDRESS');
        // 确保该交易对尚未存在
        require(getPair[token0][token1] == address(0), 'UniswapV2: PAIR_EXISTS');
        
        // 获取 UniswapV2Pair 合约的创建字节码
        bytes memory bytecode = type(UniswapV2Pair).creationCode;
        // 使用两个代币地址生成盐值，确保地址的确定性
        bytes32 salt = keccak256(abi.encodePacked(token0, token1));
        // 使用 CREATE2 创建新的交易对合约
        assembly {
            pair := create2(0, add(bytecode, 32), mload(bytecode), salt)
        }
        
        // 初始化新创建的交易对
        IUniswapV2Pair(pair).initialize(token0, token1);
        // 在映射中记录交易对地址（双向记录）
        getPair[token0][token1] = pair;
        getPair[token1][token0] = pair;
        // 将交易对地址添加到数组中
        allPairs.push(pair);
        // 触发交易对创建事件
        emit PairCreated(token0, token1, pair, allPairs.length);
    }

    /**
     * @dev 设置协议费用接收地址
     * @param _feeTo 新的费用接收地址，设置为非零地址时开启协议费用收取
     * 
     * 只有 feeToSetter 可以调用此函数
     * 当 feeTo 不为零地址时，协议将从每笔交易中收取 0.05% 的费用
     */
    function setFeeTo(address _feeTo) external {
        require(msg.sender == feeToSetter, 'UniswapV2: FORBIDDEN');
        feeTo = _feeTo;
    }

    /**
     * @dev 设置新的费用设置者地址
     * @param _feeToSetter 新的费用设置者地址
     * 
     * 只有当前的 feeToSetter 可以调用此函数，用于转移管理权限
     */
    function setFeeToSetter(address _feeToSetter) external {
        require(msg.sender == feeToSetter, 'UniswapV2: FORBIDDEN');
        feeToSetter = _feeToSetter;
    }
}
