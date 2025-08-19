pragma solidity =0.5.16;

import './interfaces/IUniswapV2ERC20.sol';
import './libraries/SafeMath.sol';

/**
 * @title UniswapV2ERC20
 * @dev Uniswap V2 的 ERC20 代币实现，用作流动性提供者代币（LP代币）
 * 
 * 该合约实现了标准的 ERC20 功能，同时支持 EIP-712 签名授权（permit）
 * 主要特性：
 * 1. 标准 ERC20 功能（转账、授权等）
 * 2. EIP-712 签名授权，允许通过签名进行授权而无需发送交易
 * 3. 用作 Uniswap V2 交易对的流动性代币
 */
contract UniswapV2ERC20 is IUniswapV2ERC20 {
    using SafeMath for uint;

    // 代币名称
    string public constant name = 'Uniswap V2';
    // 代币符号
    string public constant symbol = 'UNI-V2';
    // 代币精度（小数位数）
    uint8 public constant decimals = 18;
    // 代币总供应量
    uint  public totalSupply;
    // 地址余额映射
    mapping(address => uint) public balanceOf;
    // 授权额度映射：owner => spender => amount
    mapping(address => mapping(address => uint)) public allowance;

    // EIP-712 域分隔符，用于签名验证
    bytes32 public DOMAIN_SEPARATOR;
    // Permit 函数的类型哈希，用于 EIP-712 签名
    // keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");
    bytes32 public constant PERMIT_TYPEHASH = 0x6e71edae12b1b97f4d1f60370fef10105fa2faae0126114a169c64845d6126c9;
    // 每个地址的 nonce，用于防止重放攻击
    mapping(address => uint) public nonces;

    // 授权事件：当授权额度发生变化时触发
    event Approval(address indexed owner, address indexed spender, uint value);
    // 转账事件：当代币转移时触发
    event Transfer(address indexed from, address indexed to, uint value);

    /**
     * @dev 构造函数，初始化 EIP-712 域分隔符
     * 域分隔符用于防止不同合约或链之间的签名重放攻击
     */
    constructor() public {
        uint chainId;
        // 使用内联汇编获取当前链ID
        assembly {
            chainId := chainid
        }
        // 计算 EIP-712 域分隔符
        DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                keccak256('EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)'),
                keccak256(bytes(name)),
                keccak256(bytes('1')),
                chainId,
                address(this)
            )
        );
    }

    /**
     * @dev 内部铸币函数，增加总供应量和指定地址的余额
     * @param to 接收新铸造代币的地址
     * @param value 铸造的代币数量
     */
    function _mint(address to, uint value) internal {
        totalSupply = totalSupply.add(value);
        balanceOf[to] = balanceOf[to].add(value);
        emit Transfer(address(0), to, value);
    }

    /**
     * @dev 内部销毁函数，减少总供应量和指定地址的余额
     * @param from 销毁代币的地址
     * @param value 销毁的代币数量
     */
    function _burn(address from, uint value) internal {
        balanceOf[from] = balanceOf[from].sub(value);
        totalSupply = totalSupply.sub(value);
        emit Transfer(from, address(0), value);
    }

    /**
     * @dev 内部授权函数，设置授权额度并触发事件
     * @param owner 代币所有者地址
     * @param spender 被授权者地址
     * @param value 授权的代币数量
     */
    function _approve(address owner, address spender, uint value) private {
        allowance[owner][spender] = value;
        emit Approval(owner, spender, value);
    }

    /**
     * @dev 内部转账函数，执行代币转移并触发事件
     * @param from 发送者地址
     * @param to 接收者地址
     * @param value 转账的代币数量
     */
    function _transfer(address from, address to, uint value) private {
        balanceOf[from] = balanceOf[from].sub(value);
        balanceOf[to] = balanceOf[to].add(value);
        emit Transfer(from, to, value);
    }

    /**
     * @dev 授权函数，允许指定地址花费调用者的代币
     * @param spender 被授权者地址
     * @param value 授权的代币数量
     * @return 总是返回 true
     */
    function approve(address spender, uint value) external returns (bool) {
        _approve(msg.sender, spender, value);
        return true;
    }

    /**
     * @dev 转账函数，将调用者的代币转移给指定地址
     * @param to 接收者地址
     * @param value 转账的代币数量
     * @return 总是返回 true
     */
    function transfer(address to, uint value) external returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    /**
     * @dev 代理转账函数，使用授权额度代表他人转账
     * @param from 发送者地址
     * @param to 接收者地址
     * @param value 转账的代币数量
     * @return 总是返回 true
     */
    function transferFrom(address from, address to, uint value) external returns (bool) {
        // 如果授权额度不是无限大，则减少授权额度
        if (allowance[from][msg.sender] != uint(-1)) {
            allowance[from][msg.sender] = allowance[from][msg.sender].sub(value);
        }
        _transfer(from, to, value);
        return true;
    }

    /**
     * @dev EIP-712 签名授权函数，允许通过签名进行授权而无需发送交易
     * @param owner 代币所有者地址
     * @param spender 被授权者地址
     * @param value 授权的代币数量
     * @param deadline 签名的截止时间
     * @param v 签名的 v 参数
     * @param r 签名的 r 参数
     * @param s 签名的 s 参数
     */
    function permit(address owner, address spender, uint value, uint deadline, uint8 v, bytes32 r, bytes32 s) external {
        require(deadline >= block.timestamp, 'UniswapV2: EXPIRED');
        // 构造 EIP-712 签名消息
        bytes32 digest = keccak256(
            abi.encodePacked(
                '\x19\x01',
                DOMAIN_SEPARATOR,
                keccak256(abi.encode(PERMIT_TYPEHASH, owner, spender, value, nonces[owner]++, deadline))
            )
        );
        // 恢复签名者地址
        address recoveredAddress = ecrecover(digest, v, r, s);
        require(recoveredAddress != address(0) && recoveredAddress == owner, 'UniswapV2: INVALID_SIGNATURE');
        // 执行授权
        _approve(owner, spender, value);
    }
}
