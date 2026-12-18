//
//  QCWhatsAppModel.h
//  QCBandSDK
//
//  WhatsApp control (long packet 0x7C).
//  WhatsApp 控制（长包 0x7C）。
//
//  Transport / 通道:
//  Every subcommand is one or more DFU frames: 0xBC + type 0x7C.
//  A 16-byte short command cannot carry a QR or opus chunk (max 255 packets,
//  QR up to 61952 bytes), so this follows the same long-packet path as 0x7B.
//  每个子指令都是 DFU 长包：0xBC + 类型 0x7C。
//  16 字节短包装不下二维码或 opus（最多 255 包，二维码可达 61952 字节），因此与 0x7B 同一条长包通道。
//
//  Packet index / 分包:
//  total is 1...255, current index is 0...total-1.
//  A single packet uses total=1, index=0.
//  The receiver echoes the index it just got.
//  总包数 1～255，当前包号从 0 到总包数-1。
//  只有一包时总包数=1、当前包号=0。接收方原样回刚收到的包号。
//
//  Doc gaps fixed here so firmware and the app share one layout / 文档缺口，固件与 APP 按下面约定对齐:
//  0x06 is a voice notification only: UTF-16LE phone, sequence, UTF-16LE nickname, duration.
//  It contains no Opus or total/index fields. Audio stays on the phone for 0x09 playback.
//  3. 0x04 says the transcribed text is later sent with 0x07. 0x07 is firmware -> app.
//     The app only puts the text on the last 0x04 ACK. The watch sends 0x07 itself if it wants the text delivered.
//     0x04 写「后续用 0x07 发出去」。0x07 是固件发给 APP。APP 只在 0x04 最后一包应答里带文字。
//
//  Integers of 2 or 4 bytes are little-endian.
//  0x06 phone is UTF-16LE without BOM; nickname is UTF-16LE without BOM. 0x08 keeps its existing encoding.
//  0x04 transcription replies use UTF-16 LE without BOM. Other message text is NSUnicodeStringEncoding: BOM FF FE, then UTF-16 LE.
//  2/4 字节整数为小端。
//  0x06 电话使用无 BOM UTF-16LE，昵称使用无 BOM UTF-16LE；0x08 保持原编码。
//  消息正文是 NSUnicodeStringEncoding：BOM FF FE，随后 UTF-16 小端。
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Band-side message sequence base. The watch uses 0x80000000 + n, cleared only on unbind.
/// 手环侧消息序号基数。手环使用 0x80000000 + 累加值，只在解绑后清 0。
static const uint32_t QCWhatsAppBandSequenceBase = 0x80000000u;

/// Preset text slots / 预设文本槽位数。
static const NSInteger QCWhatsAppPresetSlotCount = 10;

/// Max UTF-16 LE bytes of one preset text. No BOM, so 100 bytes is about 50 characters.
/// 单条预设文本最大字节数。UTF-16 小端，不含 BOM，100 字节约 50 个字。
static const NSInteger QCWhatsAppPresetTextMaxBytes = 100;

/// Opus / QR bytes in one protocol packet. 255 packets cover a 61952-byte QR.
/// 每个协议包携带的 opus / 二维码字节数。255 包可以覆盖 61952 字节二维码。
static const NSInteger QCWhatsAppChunkBytes = 256;

typedef NS_ENUM(uint8_t, QCWhatsAppSubcommand) {
    /// App tells bind state and whether to clear messages. Firmware returns the message count.
    /// APP 下发绑定状态和是否清零，固件回当前消息条数。
    QCWhatsAppSubcommandBindStatus = 0x00,
    /// App sends the bind QR to the watch. Firmware ACKs each packet index.
    /// APP 把绑定二维码发给手表，固件按包号应答。
    QCWhatsAppSubcommandQRCode = 0x01,
    /// App reports whether WhatsApp authorization succeeded. Firmware sends no BB.
    /// APP 通知授权结果。固件不回 BB。
    QCWhatsAppSubcommandAuthResult = 0x02,
    /// App writes up to 10 preset replies, each at most 100 bytes.
    /// APP 写入最多 10 条预设回复，每条最多 100 字节。
    QCWhatsAppSubcommandPresetText = 0x03,
    /// Watch sends opus for speech-to-text. App ACKs each index and attaches text on the last packet.
    /// 固件请求语音转文字。APP 按包号应答，最后一包带上文字。
    QCWhatsAppSubcommandSpeechToText = 0x04,
    /// Watch sends a voice message. App ACKs the index and whether the send succeeded.
    /// 固件发送语音消息。APP 回包号，以及是否发送成功。
    QCWhatsAppSubcommandWatchVoice = 0x05,
    /// App pushes a received voice message to the watch.
    /// APP 把收到的语音消息推给手表。
    QCWhatsAppSubcommandAppVoice = 0x06,
    /// Watch sends a text message. App replies 0 = sent, 1 = failed.
    /// 固件发送文字消息。APP 回 0 成功、1 失败。
    QCWhatsAppSubcommandWatchText = 0x07,
    /// App pushes a text message to the watch.
    /// APP 把文字消息推给手表。
    QCWhatsAppSubcommandAppText = 0x08,
    /// Watch asks the phone to play, pause or resume a voice message.
    /// 固件要求手机播放、暂停或继续某条语音。
    QCWhatsAppSubcommandVoiceControl = 0x09,
    /// App logs out of WhatsApp and sends the result. Firmware sends no BB.
    /// APP 退出登录并带上结果。固件不回 BB。
    QCWhatsAppSubcommandLogout = 0x0A,
};

typedef NS_ENUM(uint8_t, QCWhatsAppBindState) {
    QCWhatsAppBindStateUnbound = 0x00, ///< Not bound. 未绑定
    QCWhatsAppBindStateBound = 0x01,   ///< Bound. 已绑定
};

typedef NS_ENUM(uint8_t, QCWhatsAppClearFlag) {
    /// Keep the watch message count. 不需要清 0
    QCWhatsAppClearFlagKeep = 0x00,
    /// App count does not match the watch, clear messages to 0. 条数不一致，消息清 0
    QCWhatsAppClearFlagReset = 0x01,
};

typedef NS_ENUM(uint8_t, QCWhatsAppQRType) {
    QCWhatsAppQRTypePNG = 0x01,  ///< PNG image. PNG 图片
    QCWhatsAppQRTypeJPEG = 0x02, ///< JPEG image. JPEG 图片
    /// QR payload text. The firmware draws it when it is waiting for the code.
    /// 二维码原文。手表处于等待接收状态时，由固件画成二维码。
    QCWhatsAppQRTypeText = 0x03,
};

typedef NS_ENUM(uint8_t, QCWhatsAppAuthResult) {
    QCWhatsAppAuthResultFailed = 0x00,  ///< Authorization failed. 授权失败
    QCWhatsAppAuthResultSuccess = 0x01, ///< Authorization succeeded. 授权成功
};

typedef NS_ENUM(uint8_t, QCWhatsAppLogoutResult) {
    QCWhatsAppLogoutResultSuccess = 0x00, ///< Logout succeeded. 退出成功
    QCWhatsAppLogoutResultFailed = 0x01,  ///< Logout failed. 退出失败
};

typedef NS_ENUM(uint8_t, QCWhatsAppPlayAction) {
    QCWhatsAppPlayActionStart = 0x01,  ///< Start playback. 开始播放
    QCWhatsAppPlayActionPause = 0x02,  ///< Pause. 暂停
    QCWhatsAppPlayActionResume = 0x03, ///< Resume. 继续
};

typedef NS_ENUM(uint8_t, QCWhatsAppPlayStatus) {
    QCWhatsAppPlayStatusPlaying = 0x00,  ///< Playing. 播放中
    QCWhatsAppPlayStatusPaused = 0x01,   ///< Paused. 已暂停
    QCWhatsAppPlayStatusFinished = 0x02, ///< Finished. 播放完成
    QCWhatsAppPlayStatusFailed = 0x03,   ///< Failed. 播放失败
};

/// 0 = the watch message was delivered, 1 = it was not.
/// 0 = 手表消息已发出，1 = 发送失败。
typedef NS_ENUM(uint8_t, QCWhatsAppSendResult) {
    QCWhatsAppSendResultSuccess = 0x00,
    QCWhatsAppSendResultFailed = 0x01,
};

typedef void (^QCWhatsAppSpeechReply)(NSString *_Nullable text);
typedef void (^QCWhatsAppSendReply)(BOOL sent);
typedef void (^QCWhatsAppPlayReply)(QCWhatsAppPlayStatus status);

/// Called only after the watch's last 0x04 packet. reply puts the transcript on that last ACK.
/// 只在固件 0x04 最后一包到齐后调用。reply 把转写文字放进这包应答。
/// Reply text uses UTF-16LE without BOM (maximum 65532 bytes). No automatic empty-text timeout.
/// Keep the reply block for asynchronous recognition; disconnect/logout invalidates it.
/// 文字使用无 BOM 的 UTF-16LE，最多 65532 字节；不会超时自动回复空文字。
/// 异步识别时保留本次 reply；断线或退出登录后旧 reply 无效。
typedef void (^QCWhatsAppSpeechHandler)(NSData *opus, QCWhatsAppSpeechReply reply);

/// Watch voice message is complete. reply(YES) tells the watch the send succeeded.
/// 手表语音消息已收齐。reply(YES) 表示发送成功。
typedef void (^QCWhatsAppVoiceHandler)(NSString *phone, uint32_t sequence, NSData *opus, QCWhatsAppSendReply reply);

/// Watch text message. reply(YES) means the app accepted it.
/// 手表文字消息。reply(YES) 表示 APP 已收下。
typedef void (^QCWhatsAppTextHandler)(NSString *phone, uint32_t sequence, NSString *text, QCWhatsAppSendReply reply);

/// Watch playback command. reply with the phone's current play status.
/// 手表播放控制。reply 回手机当前播放状态。
typedef void (^QCWhatsAppControlHandler)(uint32_t sequence, QCWhatsAppPlayAction action, QCWhatsAppPlayReply reply);

NS_ASSUME_NONNULL_END
