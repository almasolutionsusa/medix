//
//  vhECGSinSignal.h
//  vhECGTrendModule
//
//  Created by moon_zm on 2025/11/7.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN
@protocol vhECGSinSignalDelegate;
@interface vhECGSinSignal : NSObject{
    id <vhECGSinSignalDelegate> delegate;
}
@property (nonatomic) id <vhECGSinSignalDelegate> delegate;
-(void)start_signal;
@end

@protocol vhECGSinSignalDelegate <NSObject>
@required
-(void)signal:(NSMutableArray <NSMutableArray <NSNumber *>*>*)ecg_array;
@end

NS_ASSUME_NONNULL_END
