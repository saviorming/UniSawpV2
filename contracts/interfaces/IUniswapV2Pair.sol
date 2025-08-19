pragma solidity >=0.5.0;

/**
 * @title IUniswapV2Pair
 * @dev Uniswap V2 交易对合约接口
 * 
 * 交易对合约是 Uniswap V2 的核心，实现了自动做市商(AMM)功能
 * 主要功能包括：
 * 1. ERC20 代币功能（作为流动性代币）
 * 2. 流动性提供和移除
 * 3. 代币交换
 * 4. 价格预言机（累积价格）
 * 5. 协议费用收取
 */
interface IUniswapV2Pair {
    // === ERC20 相关事件 ===
    // 授权事件：当授权额度发生变化时触发
    event Approval(address indexed owner, address indexed spender, uint value);
    // 转账事件：当代币转移时触发
    event Transfer(address indexed from, address indexed to, uint value);

    // === ERC20 基本信息函数 ===
    // 获取代币名称
    function name() external pure returns (string memory);
    // 获取代币符号
    function symbol() external pure returns (string memory);
    // 获取代币精度
    function decimals() external pure returns (uint8);
    // 获取代币总供应量
    function totalSupply() external view returns (uint);
    // 获取指定地址的代币余额
    function balanceOf(address owner) external view returns (uint);
    // 获取授权额度
    function allowance(address owner, address spender) external view returns (uint);

    // === ERC20 转账和授权函数 ===
    // 授权指定地址花费调用者的代币
    function approve(address spender, uint value) external returns (bool);
    // 将调用者的代币转移给指定地址
    function transfer(address to, uint value) external returns (bool);
    // 使用授权额度代表他人转账
    function transferFrom(address from, address to, uint value) external returns (bool);

    // === EIP-712 签名授权相关 ===
    // 获取 EIP-712 域分隔符
    function DOMAIN_SEPARATOR() external view returns (bytes32);
    // 获取 Permit 函数的类型哈希
    function PERMIT_TYPEHASH() external pure returns (bytes32);
    // 获取指定地址的当前 nonce 值
    function nonces(address owner) external view returns (uint);
    // EIP-712 签名授权函数
    function permit(address owner, address spender, uint value, uint deadline, uint8 v, bytes32 r, bytes32 s) external;

    // === Uniswap V2 特有事件 ===
    // 流动性添加事件：当流动性被添加时触发
    event Mint(address indexed sender, uint amount0, uint amount1);
    // 流动性移除事件：当流动性被移除时触发
    event Burn(address indexed sender, uint amount0, uint amount1, address indexed to);
    // 代币交换事件：当代币交换发生时触发
    event Swap(
        address indexed sender,
        uint amount0In,
        uint amount1In,
        uint amount0Out,
        uint amount1Out,
        address indexed to
    );
    // 储备量同步事件：当储备量更新时触发
    event Sync(uint112 reserve0, uint112 reserve1);

    // === 交易对状态查询函数 ===
    // 获取最小流动性常量
    function MINIMUM_LIQUIDITY() external pure returns (uint);
    // 获取创建此交易对的工厂合约地址
    function factory() external view returns (address);
    // 获取第一个代币地址
    function token0() external view returns (address);
    // 获取第二个代币地址
    function token1() external view returns (address);
    // 获取当前储备量和最后更新时间
    function getReserves() external view returns (uint112 reserve0, uint112 reserve1, uint32 blockTimestampLast);
    // 获取 token0 的累积价格
    function price0CumulativeLast() external view returns (uint);
    // 获取 token1 的累积价格
    function price1CumulativeLast() external view returns (uint);
    // 获取上次收费时的 k 值（reserve0 * reserve1）
    function kLast() external view returns (uint);

    // === 核心交易函数 ===
    // 添加流动性，返回铸造的流动性代币数量
    function mint(address to) external returns (uint liquidity);
    // 移除流动性，返回提取的两种代币数量
    function burn(address to) external returns (uint amount0, uint amount1);
    // 执行代币交换
    function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external;
    // 强制平衡代币余额与储备量
    function skim(address to) external;
    // 强制储备量与代币余额同步
    function sync() external;

    // === 初始化函数 ===
    // 初始化交易对（仅限工厂合约调用）
    function initialize(address, address) external;
}
