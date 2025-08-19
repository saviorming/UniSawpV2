pragma solidity =0.5.16;

/**
 * @title SafeMath
 * @dev 安全数学运算库
 * 
 * 提供防止溢出的数学运算功能，来源于 DappHub
 * 参考：https://github.com/dapphub/ds-math
 * 
 * 在 Solidity 0.8.0 之前，整数运算不会自动检查溢出
 * 这个库通过 require 语句确保运算安全
 * 
 * 主要功能：
 * 1. 安全加法（防止溢出）
 * 2. 安全减法（防止下溢）
 * 3. 安全乘法（防止溢出）
 * 
 * 在 Uniswap V2 中用于：
 * - 代币数量计算
 * - 流动性计算
 * - 价格计算
 * - 防止恶意攻击
 */
library SafeMath {
    /**
     * @dev 安全加法运算
     * @param x 第一个加数
     * @param y 第二个加数
     * @return z 加法结果
     * 
     * 检查溢出：确保结果大于等于第一个操作数
     * 如果发生溢出，交易会回滚
     */
    function add(uint x, uint y) internal pure returns (uint z) {
        require((z = x + y) >= x, 'ds-math-add-overflow');
    }

    /**
     * @dev 安全减法运算
     * @param x 被减数
     * @param y 减数
     * @return z 减法结果
     * 
     * 检查下溢：确保结果小于等于被减数
     * 如果发生下溢，交易会回滚
     */
    function sub(uint x, uint y) internal pure returns (uint z) {
        require((z = x - y) <= x, 'ds-math-sub-underflow');
    }

    /**
     * @dev 安全乘法运算
     * @param x 第一个乘数
     * @param y 第二个乘数
     * @return z 乘法结果
     * 
     * 检查溢出：
     * 1. 如果 y 为 0，结果必须为 0
     * 2. 否则，结果除以 y 应该等于 x
     * 如果发生溢出，交易会回滚
     */
    function mul(uint x, uint y) internal pure returns (uint z) {
        require(y == 0 || (z = x * y) / y == x, 'ds-math-mul-overflow');
    }
}
