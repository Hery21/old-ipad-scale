#import "SCProxyProtocol.h"

#import "SCEngine.h"
#import "SCInput.h"

@interface SCProxyProtocol () <NSURLSessionDataDelegate>
@end

@implementation SCProxyProtocol {
    NSURLSession *_session;
    NSThread *_clientThread;
}

+ (BOOL)canInitWithRequest:(NSURLRequest *)request {
    NSString *scheme = request.URL.scheme.lowercaseString;
    if (![scheme isEqualToString:@"http"] && ![scheme isEqualToString:@"https"])
        return NO;
    return SCIsTailnetHost(request.URL.host, [SCEngine shared].status.peers);
}

+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request {
    return request;
}

- (void)startLoading {
    _clientThread = [NSThread currentThread]; // the client must be called on this one
    NSURLSessionConfiguration *configuration =
        [NSURLSessionConfiguration defaultSessionConfiguration];
    configuration.protocolClasses = @[]; // or this class would be asked again
    configuration.connectionProxyDictionary = @{
        @"HTTPEnable" : @YES,
        @"HTTPProxy" : @"127.0.0.1",
        @"HTTPPort" : @(SCProxyPort),
        @"HTTPSEnable" : @YES,
        @"HTTPSProxy" : @"127.0.0.1",
        @"HTTPSPort" : @(SCProxyPort),
    };
    _session = [NSURLSession sessionWithConfiguration:configuration
                                             delegate:self
                                        delegateQueue:nil];
    [[_session dataTaskWithRequest:self.request] resume];
}

- (void)stopLoading {
    [_session invalidateAndCancel];
}

- (void)onClientThread:(dispatch_block_t)block {
    [self performSelector:@selector(run:)
                 onThread:_clientThread
               withObject:block
            waitUntilDone:NO
                    modes:@[ NSDefaultRunLoopMode, NSRunLoopCommonModes ]];
}

- (void)run:(dispatch_block_t)block {
    block();
}

- (void)URLSession:(NSURLSession *)session
                          task:(NSURLSessionTask *)task
    willPerformHTTPRedirection:(NSHTTPURLResponse *)response
                    newRequest:(NSURLRequest *)request
             completionHandler:(void (^)(NSURLRequest *))completionHandler {
    completionHandler(nil); // the web view follows it itself, perhaps out of the tailnet
    [self onClientThread:^{
        [self.client URLProtocol:self wasRedirectedToRequest:request redirectResponse:response];
        [self.client URLProtocol:self
                didFailWithError:[NSError errorWithDomain:NSCocoaErrorDomain
                                                     code:NSUserCancelledError
                                                 userInfo:nil]];
    }];
    [session invalidateAndCancel];
}

- (void)URLSession:(NSURLSession *)session
              dataTask:(NSURLSessionDataTask *)task
    didReceiveResponse:(NSURLResponse *)response
     completionHandler:(void (^)(NSURLSessionResponseDisposition))completionHandler {
    [self onClientThread:^{
        [self.client URLProtocol:self
              didReceiveResponse:response
              cacheStoragePolicy:NSURLCacheStorageNotAllowed];
    }];
    completionHandler(NSURLSessionResponseAllow);
}

- (void)URLSession:(NSURLSession *)session
          dataTask:(NSURLSessionDataTask *)task
    didReceiveData:(NSData *)data {
    [self onClientThread:^{
        [self.client URLProtocol:self didLoadData:data];
    }];
}

- (void)URLSession:(NSURLSession *)session
                    task:(NSURLSessionTask *)task
    didCompleteWithError:(NSError *)error {
    if ([error.domain isEqualToString:NSURLErrorDomain] && error.code == NSURLErrorCancelled)
        return;
    [self onClientThread:^{
        if (error)
            [self.client URLProtocol:self didFailWithError:error];
        else
            [self.client URLProtocolDidFinishLoading:self];
    }];
    [session finishTasksAndInvalidate];
}

@end
