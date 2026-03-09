//
//  vhECGRealTimeView.h
//  vhECGTrendModule
//
//  Created by moon_zm on 2025/11/7.
//

#import <TargetConditionals.h>
//#import "vhECGRealTimeOSControl.h"

#ifndef vhECGRealTimeOSControl_h
#define vhECGRealTimeOSControl_h

#if TARGET_OS_IOS
#import <UIKit/UIKit.h>
#else
#import <Cocoa/Cocoa.h>
#endif

#if TARGET_OS_OSX
#define UIColor NSColor
#define UIFont NSFont
#define CGRect NSRect
#define UIView NSView
#endif

#endif /* vhECGRealTimeOSControl_h */

typedef NS_ENUM(NSInteger, vhECGRealTimeView_Style) {
    vhECGRealTimeView_Style_12x1 = 1,
    vhECGRealTimeView_Style_6x2 = 2,
    vhECGRealTimeView_Style_3x4 = 3,
    vhECGCustom_Style = 4,
    vhECGRealTimeView_Style_limb_leads = 5      //6x1
};


// vhECGRealTimeView_Standard_Auto
// Standard Show at vhECGRealTimeView_Style_6x2 vhECGRealTimeView_Style_limb_leads
// 如果定标重合，则只显示偶数行的定标 at vhECGRealTimeView_Style_12x1
// 只显示长导联的定标， 其他定标不显示 at vhECGRealTimeView_Style_3x4
typedef NS_ENUM(NSInteger, vhECGRealTimeView_Standard) {
    vhECGRealTimeView_Standard_Show = 1,
    vhECGRealTimeView_Standard_Hidden = 2,
    vhECGRealTimeView_Standard_Auto = 0     //Default
};

NS_ASSUME_NONNULL_BEGIN
@protocol vhECGRealTimeViewDelegate;

@interface vhECGRealTimeView:UIView
@property (nonatomic) id <vhECGRealTimeViewDelegate> _Nullable delegate;
@property (nonatomic) NSArray *ecg_name_array;
@property (nonatomic) NSArray <NSNumber *>*ecg_lead_status;
@property (nonatomic) vhECGRealTimeView_Style style;
@property (nonatomic) NSString *long_lead_name;
@property (nonatomic) vhECGRealTimeView_Standard standard_style;
@property (nonatomic) float x_speed;
@property (nonatomic) float y_rate;
@property (nonatomic) float view_fresh;
@property (nonatomic) float ECG_rate;
@property (nonatomic) float pix_per_mm;
@property (nonatomic) NSUInteger space_pix;     //distance from drawing header to line,default is 2 mm;
@property (nonatomic) float space3x4PerRow;     //default is 0.f mm;
@property (nonatomic) float space6x2PerRow;     //default is 0.f mm;
@property (nonatomic) float ecg_line_width;
@property (nonatomic) UIColor *ecg_line_color;
@property (nonatomic) UIColor *standard_text_color;
@property (nonatomic) UIFont *standard_text_font;
@property (nonatomic) UIColor *lost_line_color;

@property (nonatomic) float background_weak_line_width;
@property (nonatomic) float background_line_width;
@property (nonatomic) float background_board_line_width;
@property (nonatomic) UIColor *background_weak_line_color;
@property (nonatomic) UIColor *background_line_color;
@property (nonatomic) UIColor *background_board_line_color;
@property (nonatomic) UIColor *background_color;

-(BOOL)add_realtime_ECG_in_thread:(NSArray <NSArray <NSNumber *>*>* )ecg_array;

//clean ECG in control cache.
-(BOOL)cleanControlCache;
@end

@protocol vhECGRealTimeViewDelegate <NSObject>
@optional
-(void)clickedLead:(NSString *)lead_name;
@end

NS_ASSUME_NONNULL_END
