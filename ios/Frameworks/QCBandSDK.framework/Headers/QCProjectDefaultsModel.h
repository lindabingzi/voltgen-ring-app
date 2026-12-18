#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Device information. 设备信息。
@interface QCProjectDefaultsModel : NSObject
/// Default Bluetooth name. 默认蓝牙名称，可能与完整广播名称不同。
@property (nonatomic, copy) NSString *bluetoothName;
/// Base Bluetooth MAC, uppercase and colon-separated. 基础蓝牙 MAC，大写冒号分隔。
@property (nonatomic, copy) NSString *macAddress;
/// Hardware version. 硬件版本。
@property (nonatomic, copy) NSString *hardwareVersion;
/// Firmware type; preserves underscores. 固件类型，保留下划线。
@property (nonatomic, copy) NSString *firmwareType;
/// Firmware version; preserves underscores. 固件版本，保留下划线。
@property (nonatomic, copy) NSString *firmwareVersion;
/// Firmware build date in YYMMDD format. 固件日期，格式 YYMMDD。
@property (nonatomic, copy) NSString *firmwareDate;
@end

NS_ASSUME_NONNULL_END
