//
//  SchedualHeartRateModel.h
//  OudmonBandV2
//
//  Created by ZongBill on 2017/11/8.
//  Copyright © 2017年 ODM. All rights reserved.
//

#import <Foundation/Foundation.h>


@interface QCSchedualHeartRateModel : NSObject

@property (nonatomic, strong) NSString *date;                  // Local calendar date "yyyy-MM-dd". Sample time is that day's local 00:00 plus index * secondInterval. 本地日历日期 "yyyy-MM-dd"。采样时刻为当天本地 00:00 加序号乘 secondInterval。
@property (nonatomic, strong) NSArray<NSNumber *> *heartRates; // One value per slot from 00:00. 0 means that slot has no reading. 从 00:00 起每个时间槽一条。0 表示该槽无读数。
@property (nonatomic, assign) NSInteger secondInterval;        // Slot length in seconds, commonly 300. 时间槽长度，单位：秒，常见 300。
@property (nonatomic, assign) NSInteger serverID;              // Server id. 服务器 ID
@property (nonatomic, assign) NSInteger updateTime;            // Server update time, unit: ms. 服务器更新时间，单位：毫秒
@property (nonatomic, assign) BOOL isSync;                     // Whether synced to server. 是否已同步服务器
@property (nonatomic, strong) NSString *deviceID;              // Device id, usually MAC. 设备 ID，一般为 Mac 地址
@property (nonatomic, strong) NSString *deviceType;            // Device type, e.g. T90H_V1_0/. 设备类型

@end
