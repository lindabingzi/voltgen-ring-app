//
//  QCHealthScore.h
//  QCBandSDK
//
//  Activity and sleep scores. The scoring rules stay inside the SDK.
//  活动与睡眠评分。评分规则在 SDK 内部实现。
//

#import <Foundation/Foundation.h>

@class QCSleepModel;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, QCActivityScoreLevel) {
    QCActivityScoreLevelLow = 0,
    QCActivityScoreLevelFair,
    QCActivityScoreLevelGood,
    QCActivityScoreLevelExcellent
};

@interface QCSleepScoreResult : NSObject

/// Sleep score, 0...100. 0 when there is no valid sleep.
/// 睡眠评分，0～100。没有有效睡眠时为 0。
@property (nonatomic, assign, readonly) NSInteger score;

/// Display efficiency derived from `score` inside the SDK. 0 when there is no valid sleep.
/// 由评分得到的展示效率。没有有效睡眠时为 0。
@property (nonatomic, assign, readonly) NSInteger efficiency;

/// Deep + light + REM + awake minutes.
/// 深睡、浅睡、快速眼动、清醒分钟数之和。
@property (nonatomic, assign, readonly) NSInteger totalMinutes;

/// Deep sleep minutes.
/// 深睡分钟数。
@property (nonatomic, assign, readonly) NSInteger deepMinutes;

/// Light sleep minutes.
/// 浅睡分钟数。
@property (nonatomic, assign, readonly) NSInteger lightMinutes;

/// REM minutes.
/// 快速眼动分钟数。
@property (nonatomic, assign, readonly) NSInteger remMinutes;

/// Awake minutes counted in the score.
/// 计入评分的清醒分钟数。
@property (nonatomic, assign, readonly) NSInteger awakeMinutes;

@end

@interface QCHealthScore : NSObject

/// Activity score, 0...100. Rules are implemented inside the SDK.
/// 活动得分，0～100。规则在 SDK 内部实现。
+ (NSInteger)activityScoreForSteps:(NSInteger)steps age:(NSInteger)age;

/// Maps an activity score to a display level.
/// 将活动得分映射为展示等级。
+ (QCActivityScoreLevel)activityLevelForScore:(NSInteger)score;

/// Sleep score from main-sleep segments. Rules are implemented inside the SDK.
/// 由主睡眠分段计算睡眠评分。规则在 SDK 内部实现。
+ (QCSleepScoreResult *)sleepScoreForSegments:(NSArray<QCSleepModel *> *)segments;

@end

NS_ASSUME_NONNULL_END
