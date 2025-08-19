pragma solidity =0.5.16;

/**
 * @title Math
 * @dev 数学运算库
 * 
 * 提供各种数学运算功能，包括：
 * 1. 最小值计算
 * 2. 平方根计算（巴比伦方法）
 * 
 * 这些函数在 Uniswap V2 中用于：
 * - 流动性计算
 * - 价格计算
 * - 安全的数学运算
 */
library Math {
    /**
     * @dev 返回两个数中的较小值
     * @param x 第一个数
     * @param y 第二个数
     * @return z 较小的数
     */
    function min(uint x, uint y) internal pure returns (uint z) {
        z = x < y ? x : y;
    }

    /**
     * @dev 计算平方根（使用巴比伦方法）
     * @param y 要计算平方根的数
     * @return z 平方根结果
     * 
     * 巴比伦方法是一种迭代算法，用于计算平方根
     * 参考：https://en.wikipedia.org/wiki/Methods_of_computing_square_roots#Babylonian_method
     * 
     * 算法原理：
     * 1. 从一个初始猜测值开始
     * 2. 通过公式 x_new = (x_old + y/x_old) / 2 不断迭代
     * 3. 直到收敛到准确值
     * 
     * 在 Uniswap V2 中用于计算流动性代币的数量
     */
    function sqrt(uint y) internal pure returns (uint z) {
        if (y > 3) {
            z = y;
            uint x = y / 2 + 1;
            while (x < z) {
                z = x;
                x = (y / x + x) / 2;
            }
        } else if (y != 0) {
            z = 1;
        }
        // 如果 y == 0，则 z 保持默认值 0
    }
}
