pragma solidity >=0.5.0;

/**
 * @title IERC20
 * @dev ERC20 代币标准接口
 * 
 * 定义了 ERC20 代币的标准功能，包括：
 * 1. 基本信息查询（名称、符号、精度等）
 * 2. 余额和总供应量查询
 * 3. 转账和授权功能
 * 4. 相关事件定义
 */
interface IERC20 {
    // 授权事件：当授权额度发生变化时触发
    event Approval(address indexed owner, address indexed spender, uint value);
    // 转账事件：当代币转移时触发
    event Transfer(address indexed from, address indexed to, uint value);

    // 获取代币名称
    function name() external view returns (string memory);
    // 获取代币符号
    function symbol() external view returns (string memory);
    // 获取代币精度（小数位数）
    function decimals() external view returns (uint8);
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
}
