pragma solidity =0.5.16;

/**
 * @title UQ112x112
 * @dev 二进制定点数处理库
 * 
 * 实现 UQ112x112 格式的定点数运算
 * 参考：https://en.wikipedia.org/wiki/Q_(number_format)
 * 
 * UQ112x112 格式说明：
 * - U: 无符号 (Unsigned)
 * - Q: 定点数格式 (Q format)
 * - 112x112: 112位整数部分 + 112位小数部分
 * 
 * 数值范围: [0, 2^112 - 1]
 * 精度: 1 / 2^112
 * 
 * 在 Uniswap V2 中用于：
 * - 价格累积计算
 * - 时间加权平均价格 (TWAP)
 * - 高精度价格表示
 */
library UQ112x112 {
    // Q112 常量：2^112，用于编码和解码定点数
    uint224 constant Q112 = 2**112;

    /**
     * @dev 将 uint112 编码为 UQ112x112 格式
     * @param y 要编码的 uint112 数值
     * @return z 编码后的 UQ112x112 格式数值
     * 
     * 编码过程：将整数左移 112 位，相当于乘以 2^112
     * 这样可以在 224 位中表示高精度的定点数
     * 永远不会溢出，因为 uint112 * 2^112 < 2^224
     */
    function encode(uint112 y) internal pure returns (uint224 z) {
        z = uint224(y) * Q112; // 永远不会溢出
    }

    /**
     * @dev 用 uint112 除以 UQ112x112，返回 UQ112x112 格式结果
     * @param x UQ112x112 格式的被除数
     * @param y uint112 格式的除数
     * @return z UQ112x112 格式的商
     * 
     * 这个函数用于计算价格比率，保持高精度
     * 结果仍然是 UQ112x112 格式，可以用于后续计算
     */
    function uqdiv(uint224 x, uint112 y) internal pure returns (uint224 z) {
        z = x / uint224(y);
    }
}
