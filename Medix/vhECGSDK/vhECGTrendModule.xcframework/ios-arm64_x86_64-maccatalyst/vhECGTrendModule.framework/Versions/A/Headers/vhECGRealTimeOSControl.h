//
//  vhECGRealTimeOSControl.h
//  vhECGTrendModule
//
//  Created by moon_zm on 2025/11/7.
//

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
