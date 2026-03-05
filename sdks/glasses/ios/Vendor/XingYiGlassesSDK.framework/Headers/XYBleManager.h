//
//  XYBleManager.h
//  XingYi_Glasses_SDK
//
//  Created by Eason on 2025/1/7.
//

#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>
#import <XingYiGlassesSDK/XYBleRespondModel.h>

NS_ASSUME_NONNULL_BEGIN

/// 文件传输类型（File transfer type）
typedef enum : NSUInteger {
    XYFileTypePhoto, ///< 传输图片（Photo）
    XYFileTypeVideo, ///< 传输视频（Video）
    XYFileTypeAudio, ///< 传输音频（Audio）
    XYFileTypeAll, ///< 传输所有图片、音视频（All）
} XYFileType;

/// 照片参数类型（Photo parameter types）
typedef enum : NSUInteger {
    XYPhotoArgumentType1280_720, ///< 1280x720
    XYPhotoArgumentType1920_1080, ///< 1920x1080
    XYPhotoArgumentType2560_1920, ///< 2560x1920
    XYPhotoArgumentType3840_2160, ///< 3840x2160
    XYPhotoArgumentType4208_3120, ///< 4208x3120
} XYPhotoArgumentType;

/// 视频参数类型-大小（Video parameter type - Size）
typedef enum : NSUInteger {
    XYVideoArgumentSizeType1920_1080, ///< 1920x1080
    XYVideoArgumentSizeType1280_720, ///< 1280x720
    XYVideoArgumentSizeType640_480, ///< 640x480
} XYVideoArgumentSizeType;

/// 视频参数类型-质量（Video parameter type - Quality）
typedef enum : NSUInteger {
    XYVideoArgumentQualityTypeLow, ///< 低-0（Low-0）
    XYVideoArgumentQualityTypeMiddle, ///< 中-1（Middle-1）
    XYVideoArgumentQualityTypeHigh, ///< 高-2（High-2）
} XYVideoArgumentQualityType;

/// 视频参数类型-时长（Video parameter type - Duration）
typedef enum : NSUInteger {
    XYVideoArgumentDurationType30, ///< 30S
    XYVideoArgumentDurationType60, ///< 60S
    XYVideoArgumentDurationType180, ///< 180S
} XYVideoArgumentDurationType;

/// 音频参数类型-时长（Audio parameter type - Duration）
typedef enum : NSUInteger {
    XYAudioArgumentDurationType60, ///< 60S
    XYAudioArgumentDurationType180, ///< 180S
    XYAudioArgumentDurationType300, ///< 300S
    XYAudioArgumentDurationType600, ///< 600S
    XYAudioArgumentDurationType1800, ///< 1800S
    XYAudioArgumentDurationType3600, ///< 3600S
    XYAudioArgumentDurationType7200, ///< 7200S
} XYAudioArgumentDurationType;

/// AI状态（AI status）
typedef enum : NSUInteger {
    XYAIStatusType_Start, ///< 开始（Start）
    XYAIStatusType_Chat, ///< 对话中（In the conversation）
    XYAIStatusType_Stop, ///< 停止（Stop）
} XYAIStatusType;

@class XYBleRespondModel;

@interface XYBleManager : NSObject

/// 单例（Singleton）
+ (XYBleManager *)sharedInstance;

/// SDK版本号（SDK version）
- (NSString *)xy_sdkVersion;

/// 开启日志（Start log）
/// - Parameter isStart: 是否开启日志（Whether to enable the log）
- (void)xy_startLog:(BOOL )isStart;

/// 开始扫描设备（Start scanning device）
- (void)xy_startScanBleDevice;

/// 停止扫描设备（Stop scanning device）
- (void)xy_stopScanBleDevice;

/// 连接设备（Connecting device）
/// - Parameter peripheral: 外设（peripheral）
- (void)xy_connectBleDevice:(CBPeripheral *)peripheral;

/// 取消连接设备（Unconnect device）
/// - Parameter peripheral: 外设（peripheral）
- (void)xy_cancelConnectBleDevice:(CBPeripheral *)peripheral;

/// 取消所有连接设备（Cancel all connected devices）
- (void)xy_cancelAllConnect;

/// 判断是否连接有外设（Check whether peripherals are connected）
- (BOOL)xy_isConnectBleDevice;


#pragma mark - 指令

/// 同步心跳包（Synchronous heartbeat packet）
- (void)openHeart;

/// 设置时间（Set time）
- (void)sendSetTime;

/// 获取电量（Obtain electricity）
- (void)sendGetBatteryVol;

/// 查询系统是否准备好（Check whether the system is ready）
- (void)sendGetSystemStatus;

/// 获取版本（Get version）
- (void)sendGetSystemVersion;

/// 获取存储信息（Get stored information）
- (void)sendGetStorageInfo;

/// 设备关机（Device shutdown）
- (void)shutDevice;

/// 设备重启（Device restart）
- (void)rebootDevice;

/// 拍照（Take a picture）
/// - Parameter pictureName: 图片名称：20241126162655（Picture name: 20241126162655）
- (void)sendTakePhoto:(NSString *)pictureName;

/// 连拍（Continuous shooting）
- (void)sendContinuePhoto;

/// 录像（Video recording）
/// - Parameter videoName: 视频名称：20241126162655（Video name: 20241126162655）
- (void)sendVideoRecord:(NSString *)videoName;

/// 录音（Audio recording）
/// - Parameter audioName: 音频名称：20241126162655（Audio name: 20241126162655）
- (void)sendAudioRecord:(NSString *)audioName;

/// 开启Wifi热点（Turn on Wifi hotspot）
- (void)requestServerOpenHotspot;

/// 关闭Wifi热点（Turn off Wifi hotspot）
- (void)closeHotspot;

/// 请求文件传输（Request file transfer）
/// - Parameter fileType: 文件类型（File type）
- (void)askFile:(XYFileType )fileType;

/// 报告某个文件接收完（Reports that a file has been received）
/// - Parameter fileType: 文件类型，XYFileTypeAll不可用（File type, XYFileTypeAll is unavailable）
/// - Parameter fileName: 文件名称（File name）
- (void)sendFileRecv:(XYFileType )fileType fileName:(NSString *)fileName;

/// 请求清空多媒体（Request to empty multimedia）
/// - Parameter fileType: 文件类型（File type）
- (void)sendClearAllMedia:(XYFileType )fileType;

/// 获取多媒体设置（Get multimedia Settings）
- (void)sendGetMediaSettings;

/// 设置拍照参数（Setting photo parameters）
/// - Parameter photoArgumentType: 拍照参数（Photo parameter）
- (void)sendSetPhotoParam:(XYPhotoArgumentType )photoArgumentType;

/// 设置录像参数（Setting recording parameters）
/// - Parameter videoArgumentSizeType: 录像大小（Video size）
/// - Parameter videoArgumentQualityType: 录像质量（Video quality）
/// - Parameter videoArgumentDurationType: 录像时长（Recording duration）
- (void)sendSetVideoParam:(XYVideoArgumentSizeType )videoArgumentSizeType videoArgumentQualityType:(XYVideoArgumentQualityType )videoArgumentQualityType videoArgumentDurationType:(XYVideoArgumentDurationType )videoArgumentDurationType;

/// 设置录音参数（Setting recording Parameters）
/// - Parameter audioArgumentType: 录音参数类型（Recording parameter types）
- (void)sendSetAudioParam:(XYAudioArgumentDurationType )audioArgumentType;

/// 设置BT蓝牙名称（Set the BT Bluetooth name）
/// - Parameter btName: BT蓝牙名称（BT Bluetooth name）
- (void)sendSetBTName:(NSString *)btName;

/// 获取智能交互开关状态（Obtain the status of the intelligent interactive switch）
- (void)sendSwst;

/// 设置智能交互开关（Set the intelligent interactive switch）
/// - Parameters:
///   - type: 类型：1佩戴检测，2拍照提示，3录像提示，4录音提示，5按键唤醒，6触摸，7闪灯，8语音唤醒（1. Wearing detection, 2. Photo prompt, 3. Video prompt, 4. Audio prompt, 5. Button wake-up, 6. Touch, 7. Flashing light, 8. Voice wake-up）
///   - isOn: 是否打开（Whether to open or not）
- (void)sendSetSwit:(NSInteger )type isOn:(BOOL )isOn;

/// 设置手机wifi（Set up mobile phone wifi）
/// - Parameters:
///   - ssid: 名称（ssid）
///   - pwd: 密码（pwd）
///   - ip: IP（ip）
- (void)sendWifiSTA:(NSString *)ssid pwd:(NSString *)pwd ip:(NSString *)ip;

/// 获取图像算法/视频防抖开关状态（Obtain the status of the image algorithm/video anti-shake switch）
- (void)sendAlgeis;

/// 设置开启关闭图像算法（Set the on/off image algorithm）
/// - Parameter isOn: 是否打开（Whether to open or not）
- (void)sendSetPhoalg:(BOOL )isOn;

/// 设置开启关闭视频防抖（Set to enable or disable video image stabilization）
/// - Parameter isOn: 是否打开（Whether to open or not）
- (void)sendSetVdoeis:(BOOL )isOn;

/// AI拍照（AI photography）
- (void)sendAiph;

/// 设置wifi开关（Set the wifi switch）
/// - Parameters:
///   - ssid: 名称（ssid）
///   - pwd: 密码（pwd）
///   - isOn: 是否打开（Whether to open or not）
- (void)sendWifiWfop:(NSString *)ssid pwd:(NSString *)pwd isOn:(BOOL )isOn;

/// 同步AI状态（Synchronize the AI status）
/// - Parameter statusType: 状态类型（Status type）
- (void)sendSound:(XYAIStatusType )statusType;

/// 停止视频录制（Stop video recording）
- (void)sendStopVideoRecord;

/// 停止音频录制（Stop audio recording）
- (void)sendStopAudioRecord;

/// 唤醒（Weak up）
- (void)sendWakeUp;

/// 获取佩戴状态（Get the wearing status）
- (void)sendGetWearState;

/// 获取BT蓝牙连接状态（Get the BT Bluetooth connection status）
- (void)sendGetBTConnectState;

/// 发送自定义Hex指令（Send a custom Hex instruction）
/// - Parameter hexStr: 指令Hex（Instruction Hex）
- (void)sendCustomHexCode:(NSString *)hexCode;

#pragma mark - 回调

/// 扫描发现设备回调（The callback of the device discovered by scanning）
@property (nonatomic, copy) void(^discoverDeviceBlock)(CBPeripheral *peripheral, NSDictionary *advertisementData, NSNumber *RSSI);
/// 连接状态回调（Connection status callback）
@property (nonatomic, copy) void(^connectStatusBlock)(BOOL isConnect);
/// 接收原始数据回调（Receive original data callback）
@property (nonatomic, copy) void(^receiveOriginalDataBlock)(NSData *respondData);
/// 接收数据回调（Receive data callback）
@property (nonatomic, copy) void(^receiveDataBlock)(XYBleRespondModel *respondModel);
/// 文件接收数据回调（File receive data callback）
@property (nonatomic, copy) void(^fileReceiveDataBlock)(NSData *fileData);
@end

NS_ASSUME_NONNULL_END
