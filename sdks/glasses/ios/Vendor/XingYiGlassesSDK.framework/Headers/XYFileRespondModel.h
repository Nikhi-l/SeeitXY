//
//  XYFileRespondModel.h
//  XingYi_Glasses_SDK
//
//  Created by Eason on 2025/1/20.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface XYFileRespondModel : NSObject

/// 文件名（File name）
@property (nonatomic, copy) NSString *fileName;
/// 文件类型：0图片，1视频，2音频（File type：0：Photo，1：Video，2：Audio）
@property (nonatomic, assign) NSInteger fileType;
/// 文件大小（File size）
@property (nonatomic, assign) NSInteger fileSize;
/// 文件数据（File data）
@property (nonatomic, strong) NSData *fileData;

@end

NS_ASSUME_NONNULL_END
