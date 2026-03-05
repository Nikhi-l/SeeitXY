//
//  XYSocketManager.h
//  XingYi_Glasses_SDK
//
//  Created by Eason on 2025/1/13.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 文件传输类型（File transfer type）
typedef enum : NSUInteger {
    XYFileDataTypePhoto, ///< 图片（Photo）
    XYFileDataTypeVideo, ///< 视频（Video）
    XYFileDataTypeAudio, ///< 音频（Audio）
} XYFileDataType;

@interface XYSocketManager : NSObject

/// 单例（Singleton）
+ (XYSocketManager *)sharedInstance;

/// 连接（Connect）
- (void)xy_connectSocket;

/// 连接状态回调（Connection status callback）
@property (nonatomic, copy) void(^connectStatusBlock)(NSError * _Nullable error);
/// 接收数据回调（Receive data callback）
@property (nonatomic, copy) void(^receiveDataBlock)(BOOL isCompleted, XYFileDataType fileDataType, NSString *fileName, NSData *data, NSInteger fileSize);
@end

NS_ASSUME_NONNULL_END
