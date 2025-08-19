pragma solidity >=0.5.0;

/**
 * @title IUniswapV2ERC20
 * @dev Uniswap V2 ERC20 代币接口，扩展了标准 ERC20 功能
 * 
 * 在标准 ERC20 基础上增加了 EIP-712 签名授权功能，包括：
 * 1. 标准 ERC20 功能
 * 2. EIP-712 域分隔符和类型哈希
 * 3. Permit 签名授权功能
 * 4. Nonce 防重放机制
 */
interface IUniswapV2ERC20 {
    // 授权事件：当授权额度发生变化时触发
    event Approval(address indexed owner, address indexed spender, uint value);
    // 转账事件：当代币转移时触发
    event Transfer(address indexed from, address indexed to, uint value);

    // 获取代币名称（纯函数，返回常量）
    function name() external pure returns (string memory);
    // 获取代币符号（纯函数，返回常量）
    function symbol() external pure returns (string memory);
    // 获取代币精度（纯函数，返回常量）
    function decimals() external pure returns (uint8);
    // 获取代币总供应量
    function totalSupply() external view returns (uint);
    // 获取指定地址的代币余额
    function balanceOf(address owner) external view returns (uint);
    // 获取授权额度：owner 授权给 spender 的代币数量
    function allowance(address owner, address spender) external view returns (uint);

    // 授权指定地址花费调用者的代币
    function approve(address spender, uint value) external returns (bool);
    // 将调用者的代币转移给指定地址
    function transfer(address to, uint value) external returns (bool);
    // 使用授权额度代表他人转账
    function transferFrom(address from, address to, uint value) external returns (bool);

    // 获取 EIP-712 域分隔符
    function DOMAIN_SEPARATOR() external view returns (bytes32);
    // 获取 Permit 函数的类型哈希
    function PERMIT_TYPEHASH() external pure returns (bytes32);
    // 获取指定地址的当前 nonce 值
    function nonces(address owner) external view returns (uint);

    // EIP-712 签名授权函数，允许通过签名进行授权而无需发送交易
    function permit(address owner, address spender, uint value, uint deadline, uint8 v, bytes32 r, bytes32 s) external;
}
