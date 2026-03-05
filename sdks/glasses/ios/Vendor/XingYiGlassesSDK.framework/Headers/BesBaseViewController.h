//
//  BesBaseViewController.h
//  BesAll
//
//  Created by 范羽 on 2021/6/10.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface BesBaseViewController : UIViewController

@property (nonatomic, weak) UIImageView *navImageV;
@property (nonatomic, weak) UILabel *navTitleLab;

@property (nonatomic, weak) UIButton *navBackBtn;
@property (nonatomic, weak) UIButton *navSetBtn;
- (void)initNavBackBtn;
- (void)initNavSetBtnWithImage:(NSString *)name;
- (void)setNavTitle:(NSString *)title;
- (void)navBackBtnClick;
- (void)navSetBtnClick;

@end

NS_ASSUME_NONNULL_END
