#import <Foundation/Foundation.h>

static void Wat3ruseLogException(NSString *where, NSException *exception) {
    NSLog(@"[wat3ruse] %@ exception %@: %@", where, exception.name, exception.reason);
}

static void Wat3ruseUncaughtExceptionHandler(NSException *exception) {
    NSLog(@"[wat3ruse] uncaught %@: %@\n%@",
          exception.name,
          exception.reason,
          [exception.callStackSymbols componentsJoinedByString:@"\n"]);
}

%hook CBLActiveUser
- (id)recentContacts {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"recentContacts", e); return [NSMutableArray array]; }
}
- (id)recommendedBoardsForCategory:(id)category {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"recommendedBoardsForCategory", e); return [NSMutableArray array]; }
}
- (id)recommendedBoardsFromFriends {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"recommendedBoardsFromFriends", e); return [NSMutableArray array]; }
}
- (id)leastUsedBoards {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"leastUsedBoards", e); return [NSMutableArray array]; }
}
- (id)suggestedBoards {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"suggestedBoards", e); return [NSMutableArray array]; }
}
- (id)notifications {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"notifications", e); return [NSMutableArray array]; }
}
- (id)networkStories {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"networkStories", e); return [NSMutableArray array]; }
}
- (id)conversations {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"conversations", e); return [NSMutableArray array]; }
}
- (id)suggestedInterests {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"suggestedInterests", e); return [NSMutableArray array]; }
}
- (id)categories {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"categories", e); return [NSMutableArray array]; }
}
- (id)interestsCategoriesBlended {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"interestsCategoriesBlended", e); return [NSMutableArray array]; }
}
- (id)nuxInterests {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"nuxInterests", e); return [NSMutableArray array]; }
}
- (id)allBoards {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"allBoards", e); return [NSMutableArray array]; }
}
- (id)twitterFriends {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"twitterFriends", e); return [NSMutableArray array]; }
}
- (id)facebookFriends {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"facebookFriends", e); return [NSMutableArray array]; }
}
- (void)loadRecentContactsWithBlock:(id)block {
    @try { %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"loadRecentContactsWithBlock", e); }
}
- (void)checkUnseenNotificationCountWithSuccess:(id)success andFailure:(id)failure {
    @try { %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"checkUnseenNotificationCount", e); }
}
- (void)clearUnseenMessageCountWithSuccess:(id)success failure:(id)failure {
    @try { %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"clearUnseenMessageCount", e); }
}
- (void)backgroundUpdateBadgeCountWithCompletion:(id)completion {
    @try { %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"backgroundUpdateBadgeCount", e); }
}
%end

%hook CBLPinterestClient
- (id)HTTPRequestOperationWithRequest:(id)request success:(id)success failure:(id)failure {
    @try { return %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"HTTPRequestOperationWithRequest", e); return nil; }
}
- (void)getPath:(id)path parameters:(id)parameters success:(id)success failure:(id)failure {
    @try { %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"getPath", e); }
}
- (void)postPath:(id)path parameters:(id)parameters success:(id)success failure:(id)failure {
    @try { %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"postPath", e); }
}
- (void)clientAuthGetPath:(id)path parameters:(id)parameters success:(id)success failure:(id)failure {
    @try { %orig; }
    @catch (NSException *e) { Wat3ruseLogException(@"clientAuthGetPath", e); }
}
%end

%ctor {
    NSSetUncaughtExceptionHandler(&Wat3ruseUncaughtExceptionHandler);
    NSLog(@"[wat3ruse] Pinterest iOS 6 fix 1.0.7 loaded");
}
