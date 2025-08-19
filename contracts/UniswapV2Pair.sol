pragma solidity =0.5.16;

import './interfaces/IUniswapV2Pair.sol';
import './UniswapV2ERC20.sol';
import './libraries/Math.sol';
import './libraries/UQ112x112.sol';
import './interfaces/IERC20.sol';
import './interfaces/IUniswapV2Factory.sol';
import './interfaces/IUniswapV2Callee.sol';

/**
 * @title UniswapV2Pair
 * @dev Uniswap V2 交易对合约，实现了自动做市商(AMM)功能
 * 
 * 该合约继承自 UniswapV2ERC20，本身就是一个 ERC20 代币（LP代币）
 * 主要功能包括：
 * 1. 流动性提供和移除
 * 2. 代币交换
 * 3. 价格预言机（累积价格）
 * 4. 协议费用收取
 */
contract UniswapV2Pair is IUniswapV2Pair, UniswapV2ERC20 {
    using SafeMath  for uint;
    using UQ112x112 for uint224;

    // 最小流动性，防止除零错误和确保池子安全性
    uint public constant MINIMUM_LIQUIDITY = 10**3;
    // ERC20 transfer 函数的选择器，用于安全转账
    bytes4 private constant SELECTOR = bytes4(keccak256(bytes('transfer(address,uint256)')));

    // 创建此交易对的工厂合约地址
    address public factory;
    // 交易对中的第一个代币地址（地址较小的）
    address public token0;
    // 交易对中的第二个代币地址（地址较大的）
    address public token1;

    // token0 的储备量，使用 uint112 节省 gas（三个变量共用一个存储槽）
    uint112 private reserve0;
    // token1 的储备量，使用 uint112 节省 gas
    uint112 private reserve1;
    // 最后更新储备量的区块时间戳，使用 uint32 节省 gas
    uint32  private blockTimestampLast;

    // token0 的累积价格，用于价格预言机
    uint public price0CumulativeLast;
    // token1 的累积价格，用于价格预言机
    uint public price1CumulativeLast;
    // 最近一次流动性事件后的 k 值（reserve0 * reserve1），用于协议费用计算
    uint public kLast;

    // 重入锁状态变量
    uint private unlocked = 1;
    
    /**
     * @dev 重入锁修饰符，防止重入攻击
     * 确保函数在执行期间不能被重复调用
     */
    modifier lock() {
        require(unlocked == 1, 'UniswapV2: LOCKED');
        unlocked = 0;
        _;
        unlocked = 1;
    }

    /**
     * @dev 获取当前储备量和最后更新时间戳
     * @return _reserve0 token0 的储备量
     * @return _reserve1 token1 的储备量
     * @return _blockTimestampLast 最后更新的区块时间戳
     */
    function getReserves() public view returns (uint112 _reserve0, uint112 _reserve1, uint32 _blockTimestampLast) {
        _reserve0 = reserve0;
        _reserve1 = reserve1;
        _blockTimestampLast = blockTimestampLast;
    }

    /**
     * @dev 安全转账函数，处理不同类型的 ERC20 代币
     * @param token 代币合约地址
     * @param to 接收地址
     * @param value 转账数量
     */
    function _safeTransfer(address token, address to, uint value) private {
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(SELECTOR, to, value));
        require(success && (data.length == 0 || abi.decode(data, (bool))), 'UniswapV2: TRANSFER_FAILED');
    }

    // 添加流动性时触发的事件
    event Mint(address indexed sender, uint amount0, uint amount1);
    // 移除流动性时触发的事件
    event Burn(address indexed sender, uint amount0, uint amount1, address indexed to);
    // 代币交换时触发的事件
    event Swap(
        address indexed sender,
        uint amount0In,
        uint amount1In,
        uint amount0Out,
        uint amount1Out,
        address indexed to
    );
    // 储备量同步时触发的事件
    event Sync(uint112 reserve0, uint112 reserve1);

    /**
     * @dev 构造函数，设置工厂合约地址
     * 调用者必须是工厂合约
     */
    constructor() public {
        factory = msg.sender;
    }

    /**
     * @dev 初始化交易对，设置两个代币地址
     * @param _token0 第一个代币地址（地址较小的）
     * @param _token1 第二个代币地址（地址较大的）
     * 
     * 只能由工厂合约在部署时调用一次
     */
    function initialize(address _token0, address _token1) external {
        require(msg.sender == factory, 'UniswapV2: FORBIDDEN');
        token0 = _token0;
        token1 = _token1;
    }

    /**
     * @dev 更新储备量和价格累积器
     * @param balance0 token0 的当前余额
     * @param balance1 token1 的当前余额
     * @param _reserve0 token0 的旧储备量
     * @param _reserve1 token1 的旧储备量
     * 
     * 在每个区块的第一次调用时更新价格累积器，用于时间加权平均价格(TWAP)
     */
    function _update(uint balance0, uint balance1, uint112 _reserve0, uint112 _reserve1) private {
        // 确保余额不会溢出 uint112
        require(balance0 <= uint112(-1) && balance1 <= uint112(-1), 'UniswapV2: OVERFLOW');
        uint32 blockTimestamp = uint32(block.timestamp % 2**32);
        uint32 timeElapsed = blockTimestamp - blockTimestampLast;
        
        // 如果时间已过且储备量不为零，更新价格累积器
        if (timeElapsed > 0 && _reserve0 != 0 && _reserve1 != 0) {
            // 使用 UQ112x112 定点数格式计算价格并累积
            price0CumulativeLast += uint(UQ112x112.encode(_reserve1).uqdiv(_reserve0)) * timeElapsed;
            price1CumulativeLast += uint(UQ112x112.encode(_reserve0).uqdiv(_reserve1)) * timeElapsed;
        }
        
        // 更新储备量和时间戳
        reserve0 = uint112(balance0);
        reserve1 = uint112(balance1);
        blockTimestampLast = blockTimestamp;
        emit Sync(reserve0, reserve1);
    }

    /**
     * @dev 如果开启了协议费用，铸造相当于 sqrt(k) 增长量 1/6 的流动性代币给协议
     * @param _reserve0 token0 的储备量
     * @param _reserve1 token1 的储备量
     * @return feeOn 是否开启了协议费用
     * 
     * 协议费用机制：
     * - 如果 feeTo 地址不为零，则开启协议费用收取
     * - 协议费用来自于流动性提供者费用的 1/6（即总交易费用的 0.05%）
     * - 通过铸造新的 LP 代币给协议来收取费用
     */
    function _mintFee(uint112 _reserve0, uint112 _reserve1) private returns (bool feeOn) {
        address feeTo = IUniswapV2Factory(factory).feeTo();
        feeOn = feeTo != address(0);
        uint _kLast = kLast; // 节省 gas
        
        if (feeOn) {
            if (_kLast != 0) {
                // 计算当前和上次的 sqrt(k)
                uint rootK = Math.sqrt(uint(_reserve0).mul(_reserve1));
                uint rootKLast = Math.sqrt(_kLast);
                
                // 如果 k 值增长了，铸造协议费用
                if (rootK > rootKLast) {
                    uint numerator = totalSupply.mul(rootK.sub(rootKLast));
                    uint denominator = rootK.mul(5).add(rootKLast);
                    uint liquidity = numerator / denominator;
                    if (liquidity > 0) _mint(feeTo, liquidity);
                }
            }
        } else if (_kLast != 0) {
            // 如果关闭了协议费用，重置 kLast
            kLast = 0;
        }
    }

    /**
     * @dev 铸造流动性代币（添加流动性）
     * @param to 接收流动性代币的地址
     * @return liquidity 铸造的流动性代币数量
     * 
     * 这是一个低级函数，应该从执行重要安全检查的合约中调用
     * 调用前需要先将代币转入此合约
     */
    function mint(address to) external lock returns (uint liquidity) {
        (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // 节省 gas
        uint balance0 = IERC20(token0).balanceOf(address(this));
        uint balance1 = IERC20(token1).balanceOf(address(this));
        uint amount0 = balance0.sub(_reserve0);
        uint amount1 = balance1.sub(_reserve1);

        bool feeOn = _mintFee(_reserve0, _reserve1);
        uint _totalSupply = totalSupply; // 必须在这里定义，因为 totalSupply 可能在 _mintFee 中更新
        
        if (_totalSupply == 0) {
            // 首次添加流动性：流动性 = sqrt(amount0 * amount1) - MINIMUM_LIQUIDITY
            liquidity = Math.sqrt(amount0.mul(amount1)).sub(MINIMUM_LIQUIDITY);
            _mint(address(0), MINIMUM_LIQUIDITY); // 永久锁定最小流动性，防止除零错误
        } else {
            // 后续添加流动性：按比例计算，取较小值确保不会破坏价格
            liquidity = Math.min(amount0.mul(_totalSupply) / _reserve0, amount1.mul(_totalSupply) / _reserve1);
        }
        
        require(liquidity > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_MINTED');
        _mint(to, liquidity);

        _update(balance0, balance1, _reserve0, _reserve1);
        if (feeOn) kLast = uint(reserve0).mul(reserve1); // 更新 k 值用于协议费用计算
        emit Mint(msg.sender, amount0, amount1);
    }

    /**
     * @dev 销毁流动性代币（移除流动性）
     * @param to 接收代币的地址
     * @return amount0 返还的 token0 数量
     * @return amount1 返还的 token1 数量
     * 
     * 这是一个低级函数，应该从执行重要安全检查的合约中调用
     * 调用前需要先将流动性代币转入此合约
     */
    function burn(address to) external lock returns (uint amount0, uint amount1) {
        (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // 节省 gas
        address _token0 = token0;                                // 节省 gas
        address _token1 = token1;                                // 节省 gas
        uint balance0 = IERC20(_token0).balanceOf(address(this));
        uint balance1 = IERC20(_token1).balanceOf(address(this));
        uint liquidity = balanceOf[address(this)];

        bool feeOn = _mintFee(_reserve0, _reserve1);
        uint _totalSupply = totalSupply; // 必须在这里定义，因为 totalSupply 可能在 _mintFee 中更新
        
        // 按比例计算返还的代币数量，使用余额确保按比例分配
        amount0 = liquidity.mul(balance0) / _totalSupply;
        amount1 = liquidity.mul(balance1) / _totalSupply;
        require(amount0 > 0 && amount1 > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_BURNED');
        
        // 销毁流动性代币并转出对应的代币
        _burn(address(this), liquidity);
        _safeTransfer(_token0, to, amount0);
        _safeTransfer(_token1, to, amount1);
        
        // 重新获取余额并更新储备量
        balance0 = IERC20(_token0).balanceOf(address(this));
        balance1 = IERC20(_token1).balanceOf(address(this));

        _update(balance0, balance1, _reserve0, _reserve1);
        if (feeOn) kLast = uint(reserve0).mul(reserve1); // 更新 k 值用于协议费用计算
        emit Burn(msg.sender, amount0, amount1, to);
    }

    /**
     * @dev 代币交换函数
     * @param amount0Out 输出的 token0 数量
     * @param amount1Out 输出的 token1 数量
     * @param to 接收输出代币的地址
     * @param data 回调数据，用于闪电贷等高级功能
     * 
     * 这是一个低级函数，应该从执行重要安全检查的合约中调用
     * 使用恒定乘积公式 x * y = k 来确保交易的有效性
     */
    function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external lock {
        require(amount0Out > 0 || amount1Out > 0, 'UniswapV2: INSUFFICIENT_OUTPUT_AMOUNT');
        (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // 节省 gas
        require(amount0Out < _reserve0 && amount1Out < _reserve1, 'UniswapV2: INSUFFICIENT_LIQUIDITY');

        uint balance0;
        uint balance1;
        { // 限制作用域避免栈过深错误
        address _token0 = token0;
        address _token1 = token1;
        require(to != _token0 && to != _token1, 'UniswapV2: INVALID_TO');
        
        // 乐观转账：先转出代币，后验证
        if (amount0Out > 0) _safeTransfer(_token0, to, amount0Out);
        if (amount1Out > 0) _safeTransfer(_token1, to, amount1Out);
        
        // 如果有回调数据，执行回调（用于闪电贷等）
        if (data.length > 0) IUniswapV2Callee(to).uniswapV2Call(msg.sender, amount0Out, amount1Out, data);
        
        // 获取当前余额
        balance0 = IERC20(_token0).balanceOf(address(this));
        balance1 = IERC20(_token1).balanceOf(address(this));
        }
        
        // 计算实际输入的代币数量
        uint amount0In = balance0 > _reserve0 - amount0Out ? balance0 - (_reserve0 - amount0Out) : 0;
        uint amount1In = balance1 > _reserve1 - amount1Out ? balance1 - (_reserve1 - amount1Out) : 0;
        require(amount0In > 0 || amount1In > 0, 'UniswapV2: INSUFFICIENT_INPUT_AMOUNT');
        
        { // 限制作用域避免栈过深错误
        // 计算扣除手续费后的余额（手续费为 0.3%）
        uint balance0Adjusted = balance0.mul(1000).sub(amount0In.mul(3));
        uint balance1Adjusted = balance1.mul(1000).sub(amount1In.mul(3));
        // 验证恒定乘积公式：调整后的余额乘积必须大于等于原储备量乘积
        require(balance0Adjusted.mul(balance1Adjusted) >= uint(_reserve0).mul(_reserve1).mul(1000**2), 'UniswapV2: K');
        }

        _update(balance0, balance1, _reserve0, _reserve1);
        emit Swap(msg.sender, amount0In, amount1In, amount0Out, amount1Out, to);
    }

    /**
     * @dev 强制余额匹配储备量
     * @param to 接收多余代币的地址
     * 
     * 如果有人直接向合约转入代币，导致余额大于储备量，
     * 可以调用此函数将多余的代币转出
     */
    function skim(address to) external lock {
        address _token0 = token0; // 节省 gas
        address _token1 = token1; // 节省 gas
        _safeTransfer(_token0, to, IERC20(_token0).balanceOf(address(this)).sub(reserve0));
        _safeTransfer(_token1, to, IERC20(_token1).balanceOf(address(this)).sub(reserve1));
    }

    /**
     * @dev 强制储备量匹配余额
     * 
     * 如果储备量与实际余额不匹配，可以调用此函数同步储备量
     * 通常在异常情况下使用，比如代币合约有通缩机制等
     */
    function sync() external lock {
        _update(IERC20(token0).balanceOf(address(this)), IERC20(token1).balanceOf(address(this)), reserve0, reserve1);
    }
}
