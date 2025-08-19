// SPDX-License-Identifier: MIT
pragma solidity =0.5.16;

import "./interfaces/IERC20.sol";
import "./libraries/SafeMath.sol";

/**
 * @title TestToken
 * @dev 测试代币合约
 * 
 * 用于测试 Uniswap V2 功能的简单 ERC20 代币实现
 * 包含以下功能：
 * 1. 标准 ERC20 代币功能
 * 2. EIP-712 签名授权 (permit)
 * 3. 铸造和销毁功能
 * 4. 安全的数学运算
 * 
 * 这个合约主要用于：
 * - 测试 Uniswap V2 交易对创建
 * - 测试流动性添加和移除
 * - 测试代币交换功能
 * - 开发和调试环境
 */
contract TestToken is IERC20 {
    using SafeMath for uint;

    // === ERC20 基本信息 ===
    string public constant name = 'Test Token';     // 代币名称
    string public constant symbol = 'TEST';         // 代币符号
    uint8 public constant decimals = 18;            // 代币精度（18位小数）
    uint public totalSupply;                        // 代币总供应量
    mapping(address => uint) public balanceOf;      // 地址余额映射
    mapping(address => mapping(address => uint)) public allowance; // 授权额度映射

    // === EIP-712 签名授权相关 ===
    bytes32 public DOMAIN_SEPARATOR;               // EIP-712 域分隔符
    // Permit 函数的类型哈希
    // keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");
    bytes32 public constant PERMIT_TYPEHASH = 0x6e71edae12b1b97f4d1f60370fef10105fa2faae0126114a169c64845d6126c9;
    mapping(address => uint) public nonces;         // 每个地址的 nonce 值

    // === 事件定义 ===
    // 授权事件：当授权额度发生变化时触发
    event Approval(address indexed owner, address indexed spender, uint value);
    // 转账事件：当代币转移时触发
    event Transfer(address indexed from, address indexed to, uint value);

    /**
     * @dev 构造函数
     * @param _totalSupply 初始代币总供应量
     * 
     * 初始化代币合约，包括：
     * 1. 设置 EIP-712 域分隔符
     * 2. 设置初始供应量
     * 3. 将所有代币分配给部署者
     */
    constructor(uint _totalSupply) public {
        // 获取当前链 ID
        uint chainId;
        assembly {
            chainId := chainid
        }
        
        // 计算 EIP-712 域分隔符
        // 用于 permit 函数的签名验证
        DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                keccak256('EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)'),
                keccak256(bytes(name)),
                keccak256(bytes('1')),
                chainId,
                address(this)
            )
        );
        
        // 设置总供应量并分配给部署者
        totalSupply = _totalSupply;
        balanceOf[msg.sender] = _totalSupply;
        emit Transfer(address(0), msg.sender, _totalSupply);
    }

    /**
     * @dev 内部铸造函数
     * @param to 接收新代币的地址
     * @param value 铸造的代币数量
     * 
     * 增加总供应量并将新代币分配给指定地址
     */
    function _mint(address to, uint value) internal {
        totalSupply = totalSupply.add(value);
        balanceOf[to] = balanceOf[to].add(value);
        emit Transfer(address(0), to, value);
    }

    /**
     * @dev 内部销毁函数
     * @param from 销毁代币的地址
     * @param value 销毁的代币数量
     * 
     * 从指定地址销毁代币并减少总供应量
     */
    function _burn(address from, uint value) internal {
        balanceOf[from] = balanceOf[from].sub(value);
        totalSupply = totalSupply.sub(value);
        emit Transfer(from, address(0), value);
    }

    /**
     * @dev 内部授权函数
     * @param owner 代币所有者
     * @param spender 被授权者
     * @param value 授权数量
     * 
     * 设置授权额度并触发 Approval 事件
     */
    function _approve(address owner, address spender, uint value) private {
        allowance[owner][spender] = value;
        emit Approval(owner, spender, value);
    }

    /**
     * @dev 内部转账函数
     * @param from 发送者地址
     * @param to 接收者地址
     * @param value 转账数量
     * 
     * 执行代币转移并触发 Transfer 事件
     */
    function _transfer(address from, address to, uint value) private {
        balanceOf[from] = balanceOf[from].sub(value);
        balanceOf[to] = balanceOf[to].add(value);
        emit Transfer(from, to, value);
    }

    /**
     * @dev 授权函数
     * @param spender 被授权者地址
     * @param value 授权数量
     * @return 总是返回 true
     * 
     * 允许 spender 从调用者账户中花费指定数量的代币
     */
    function approve(address spender, uint value) external returns (bool) {
        _approve(msg.sender, spender, value);
        return true;
    }

    /**
     * @dev 转账函数
     * @param to 接收者地址
     * @param value 转账数量
     * @return 总是返回 true
     * 
     * 将调用者的代币转移给指定地址
     */
    function transfer(address to, uint value) external returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    /**
     * @dev 代理转账函数
     * @param from 发送者地址
     * @param to 接收者地址
     * @param value 转账数量
     * @return 总是返回 true
     * 
     * 使用授权额度代表他人转账
     * 如果授权额度不是无限大，会减少相应的授权额度
     */
    function transferFrom(address from, address to, uint value) external returns (bool) {
        if (allowance[from][msg.sender] != uint(-1)) {
            allowance[from][msg.sender] = allowance[from][msg.sender].sub(value);
        }
        _transfer(from, to, value);
        return true;
    }

    /**
     * @dev EIP-712 签名授权函数
     * @param owner 代币所有者
     * @param spender 被授权者
     * @param value 授权数量
     * @param deadline 签名过期时间
     * @param v 签名参数 v
     * @param r 签名参数 r
     * @param s 签名参数 s
     * 
     * 通过签名授权代币操作，无需发送交易
     * 实现了 EIP-2612 标准，允许通过签名进行授权
     */
    function permit(address owner, address spender, uint value, uint deadline, uint8 v, bytes32 r, bytes32 s) external {
        require(deadline >= block.timestamp, 'TestToken: EXPIRED');
        
        // 构造签名消息
        bytes32 digest = keccak256(
            abi.encodePacked(
                '\x19\x01',
                DOMAIN_SEPARATOR,
                keccak256(abi.encode(PERMIT_TYPEHASH, owner, spender, value, nonces[owner]++, deadline))
            )
        );
        
        // 恢复签名者地址并验证
        address recoveredAddress = ecrecover(digest, v, r, s);
        require(recoveredAddress != address(0) && recoveredAddress == owner, 'TestToken: INVALID_SIGNATURE');
        
        // 执行授权
        _approve(owner, spender, value);
    }
}