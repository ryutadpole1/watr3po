#import <Foundation/Foundation.h>

typedef void (^FTWikiPageCompletion)(NSString *pageTitle, NSError *error);
typedef void (^FTWikiSectionsCompletion)(NSArray *sections, NSError *error);
typedef void (^FTWikiTextCompletion)(NSString *wikitext, NSError *error);

@interface FTWiki : NSObject

+ (void)searchPage:(NSString *)query completion:(FTWikiPageCompletion)completion;
+ (void)sectionsForPage:(NSString *)page completion:(FTWikiSectionsCompletion)completion;
+ (void)wikitextForPage:(NSString *)page section:(NSInteger)section completion:(FTWikiTextCompletion)completion;
+ (NSString *)plainText:(NSString *)wikitext;
+ (NSArray *)tableRowsFromWikitext:(NSString *)wikitext;
+ (NSArray *)bulletLinesFromWikitext:(NSString *)wikitext;

@end
