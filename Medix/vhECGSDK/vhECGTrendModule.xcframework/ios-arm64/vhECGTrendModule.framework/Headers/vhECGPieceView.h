//
//  vhECGPieceView.h
//  vhECGTrendModule
//
//  Created by moon_zm on 2025/11/7.
//
#import "TargetConditionals.h"
#import "vhECGRealTimeOSControl.h"


NS_ASSUME_NONNULL_BEGIN
@protocol vhECGPieceViewDataSource;

@interface vhECGPieceView : UIView{
    UIColor *line_color;
    UIColor *lost_line_color;
    id <vhECGPieceViewDataSource> dataSource;
    NSUInteger index;
    NSUInteger data_index;
    NSArray <NSString *>*ecg_name;
    NSArray <NSNumber *>*ecg_lead_status;
    float line_width;
    float x_start_init_value;
    float x_seek_per_point;
}
@property (nonatomic) id <vhECGPieceViewDataSource> dataSource;
@property (nonatomic) NSUInteger index;
@property (nonatomic) NSUInteger data_index;
@property (nonatomic) NSArray <NSString *>*ecg_name;
@property (nonatomic) NSArray <NSNumber *>*ecg_lead_status;
@property (nonatomic) UIColor *line_color;
@property (nonatomic) UIColor *lost_line_color;
@property (nonatomic) float line_width;
@property (nonatomic) float x_start_init_value;
@property (nonatomic) float x_seek_per_point;
@property (nonatomic) BOOL isDrawNewLine;

-(void)clean_in_thread;
-(void)fresh_in_thread;
@end

@protocol vhECGPieceViewDataSource <NSObject>
@required
-(NSArray <NSArray <NSNumber *>*>*)getValueFrom:(vhECGPieceView *)pieceView;
@end
NS_ASSUME_NONNULL_END
