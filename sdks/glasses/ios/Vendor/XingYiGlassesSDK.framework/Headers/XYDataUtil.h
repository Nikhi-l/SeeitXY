//
//  XYDataUtil.h
//  XingYi_Glasses_SDK
//
//  Created by Eason on 2025/1/20.
//

#import <Foundation/Foundation.h>
#import <XingYiGlassesSDK/XYFileRespondModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface XYDataUtil : NSObject

/// 转换流数据成文件数据
/// - Parameter data: 数据
+ (XYFileRespondModel *)xy_convertStreamToFileDataWithData:(NSData *)data;
@end

NS_ASSUME_NONNULL_END
