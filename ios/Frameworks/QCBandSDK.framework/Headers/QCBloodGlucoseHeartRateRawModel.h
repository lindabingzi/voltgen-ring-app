//
//  QCBloodGlucoseRawModel.h
//  QCBandSDK
//
//  Created by steve on 2024/2/21.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface QCBloodGlucoseHeartRateRawModel : NSObject

/// PPG sample count (max 255).
/// PPG 采样点数（最大 255）。
@property (nonatomic, assign) NSInteger ppgCount;

/// Parsed value.
/// 解析后的数值。
@property (nonatomic, assign) NSInteger value;

/// Green-light PPG low byte.
/// 绿灯 PPG 低字节。
@property (nonatomic, assign) NSInteger greenLightPpgL;

/// Green-light PPG high byte.
/// 绿灯 PPG 高字节。
@property (nonatomic, assign) NSInteger greenLightPpgH;

/// X-axis acceleration low byte.
/// X 轴加速度低字节。
@property (nonatomic, assign) NSInteger xAxisL;

/// X-axis acceleration high byte.
/// X 轴加速度高字节。
@property (nonatomic, assign) NSInteger xAxisH;

/// Y-axis acceleration low byte.
/// Y 轴加速度低字节。
@property (nonatomic, assign) NSInteger yAxisL;

/// Y-axis acceleration high byte.
/// Y 轴加速度高字节。
@property (nonatomic, assign) NSInteger yAxisH;

/// Z-axis acceleration low byte.
/// Z 轴加速度低字节。
@property (nonatomic, assign) NSInteger zAxisL;

/// Z-axis acceleration high byte.
/// Z 轴加速度高字节。
@property (nonatomic, assign) NSInteger zAxisH;

/// Monotonic receive timeline, anchored to the first packet's wall clock.
/// This is NOT a sensor sampling timestamp; do not derive sampling rate from BLE arrival times.
/// 以首包墙钟时间为基准的单调接收时间轴，不是传感器采样时间，不能用于推算采样率。
@property (nonatomic, strong) NSDate *time;

/// Actual wall-clock reception time (may change when the system clock is adjusted).
/// 实际接收时刻（可能随系统校时变化）。
@property (nonatomic, strong) NSDate *receivedTime;

/// YES when count is not the previous count + 1 modulo 256. First packet is NO.
/// Marks a gap/repeat/reset without inferring its cause or fabricating missing samples.
/// count 未按模 256 连续递增时为 YES，首包为 NO；不推断丢包/重置原因，不补造数据。
@property (nonatomic, assign) BOOL sequenceDiscontinuous;

@end

NS_ASSUME_NONNULL_END
