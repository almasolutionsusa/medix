#ifdef __OBJC__
#import <UIKit/UIKit.h>
#else
#ifndef FOUNDATION_EXPORT
#if defined(__cplusplus)
#define FOUNDATION_EXPORT extern "C"
#else
#define FOUNDATION_EXPORT extern
#endif
#endif
#endif

#import "vhECGBackgroundView.h"
#import "vhECGLinesView.h"
#import "vhECGPieceView.h"
#import "vhECGRealTimeController.h"
#import "vhECGRealTimeOSControl.h"
#import "vhECGRealTimeView.h"
#import "vhECGSinSignal.h"
#import "vhECGStandardView.h"
#import "vhECGTrendModule.h"

FOUNDATION_EXPORT double vhECGTrendModuleVersionNumber;
FOUNDATION_EXPORT const unsigned char vhECGTrendModuleVersionString[];

