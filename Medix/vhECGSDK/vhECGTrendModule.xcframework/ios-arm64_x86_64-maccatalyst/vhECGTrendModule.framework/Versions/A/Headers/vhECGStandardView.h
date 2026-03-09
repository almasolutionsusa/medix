//
//  vhECGStandardView.h
//  vhECGTrendModule
//
//  Created by moon_zm on 2025/11/7.
//
#import "TargetConditionals.h"
#import "vhECGRealTimeOSControl.h"
#import "vhECGRealTimeView.h"

NS_ASSUME_NONNULL_BEGIN
@interface vhECGStandardView : UIView{
    float y_rate;                       //振幅 默认 10.f 20.f 5.f  mm/mV
    float pix_per_mm;                   //每个毫米是多少像素点 default 5.f
    float line_width;                   //线条宽度
    UIColor *line_color;                //线条颜色
    UIColor *standard_text_color;       //定标文字颜色
    UIFont *standard_text_font;         //定标文字字体
    NSArray *ecg_name_array;            //ECG name
    vhECGRealTimeView_Standard standard_style;
    vhECGRealTimeView_Style style;
}
@property (nonatomic) float y_rate;
@property (nonatomic) float pix_per_mm;
@property (nonatomic) float line_width;
@property (nonatomic) UIColor *line_color;
@property (nonatomic) UIColor *standard_text_color;
@property (nonatomic) UIFont *standard_text_font;
@property (nonatomic) NSArray *ecg_name_array;
@property (nonatomic) vhECGRealTimeView_Standard standard_style;
@property (nonatomic) vhECGRealTimeView_Style style;
@end
NS_ASSUME_NONNULL_END


