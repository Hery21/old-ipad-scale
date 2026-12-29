#import "SCBackground.h"

#import <AVFoundation/AVFoundation.h>

#import "SCEngine.h"
#import "SCLog.h"
#import "SCSettings.h"

/// One second of silence: a WAV file, 8000 samples of 8 bits.
static NSData *Silence(void) {
    const uint32_t rate = 8000;
    struct __attribute__((packed)) {
        char riff[4];
        uint32_t size;
        char wave[8];
        uint32_t formatSize;
        uint16_t format, channels;
        uint32_t rate, bytesPerSecond;
        uint16_t blockSize, bits;
        char data[4];
        uint32_t dataSize;
    } header = {"RIFF", 36 + rate, "WAVEfmt ", 16, 1, 1, rate, rate, 1, 8, "data", rate};
    NSMutableData *file = [NSMutableData dataWithBytes:&header length:sizeof header];
    [file appendData:[NSMutableData dataWithLength:rate]];
    memset((char *)file.mutableBytes + sizeof header, 0x80, rate);
    return file;
}

void SCUpdateBackground(void) {
    static AVAudioPlayer *player;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // A call, or a remote desktop with sound, stops ours. Without it iOS would put us to sleep.
        [[NSNotificationCenter defaultCenter]
            addObserverForName:AVAudioSessionInterruptionNotification
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        SCLog(@"background: sound interrupted");
                        SCUpdateBackground();
                    }];
    });
    BOOL wanted = SCSettings.runsInBackground && SCSettings.connects;
    if (wanted == player.playing)
        return;
    NSError *error;
    AVAudioSession *session = [AVAudioSession sharedInstance];
    if (!wanted) {
        [player stop];
        player = nil;
        [session setActive:NO error:NULL];
        return;
    }
    [session setCategory:AVAudioSessionCategoryPlayback
             withOptions:AVAudioSessionCategoryOptionMixWithOthers
                   error:&error];
    [session setActive:YES error:&error];
    player = [[AVAudioPlayer alloc] initWithData:Silence() error:&error];
    player.numberOfLoops = -1;
    BOOL plays = [player play];
    SCLog(@"background: %@", plays ? @"on" : error ?: (id) @"could not start");
}
