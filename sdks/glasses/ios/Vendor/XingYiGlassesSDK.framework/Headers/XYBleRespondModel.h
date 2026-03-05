//
//  XYBleRespondModel.h
//  XingYi_Glasses_SDK
//
//  Created by Eason on 2025/1/8.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface XYBleRespondModel : NSObject

/// 指令（Cmd）
@property (nonatomic, copy) NSString *cmd;
/// 状态（Status）
@property (nonatomic, copy) NSString *status;
/// 数据（Data）
@property (nonatomic, strong) NSDictionary *data;
/// 原数据（Original Data）
@property (nonatomic, strong) NSData *originalData;

@end

NS_ASSUME_NONNULL_END
