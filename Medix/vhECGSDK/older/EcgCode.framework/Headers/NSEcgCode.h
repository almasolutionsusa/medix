//
//  NSEcgCode.h
//  EcgCode
//
//  Created by Hawk on 2019/7/29.
//  Copyright © 2019 Hawk. All rights reserved.
//
/*
 Demo Code
#import <EcgCode/NSEcgCode.h>
 
 NSEcgCode *eCode = [[NSEcgCode alloc] init];
 NSEcgCode *eCode = [[NSEcgCode alloc] initWithLanguage:@"zh"];
 NSLog(@"%@",[eCode stringForCode:1000]);

*/
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN
@interface NSEcgCode:NSObject
-(id)initWithLanguage:(NSString *)language;

-(id)init;

//return nil when code string is empty
-(NSString *)stringForCode:(NSInteger)code;
@end
NS_ASSUME_NONNULL_END
