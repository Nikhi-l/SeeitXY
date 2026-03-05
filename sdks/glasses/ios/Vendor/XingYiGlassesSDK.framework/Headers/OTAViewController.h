//
//  OTAViewController.h
//  BesAll
//
//  Created by 范羽 on 2021/2/19.
//

#import <UIKit/UIKit.h>
#import <XingYiGlassesSDK/BesBaseViewController.h>

NS_ASSUME_NONNULL_BEGIN

@interface OTAViewController : BesBaseViewController

@property (nonatomic, copy) NSString *otaPath;

@property (nonatomic, copy) void(^otaStatusBlock)(BOOL isSuccess);

@end

NS_ASSUME_NONNULL_END
