import UIKit
import FirebaseCore
import FirebaseMessaging
import UserNotifications
import FirebaseAuth
import FirebaseFirestore

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate {
    
    // MARK: - UIApplicationDelegate
    
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        FirebaseApp.configure()
        
        // 通知デリゲートの設定
        UNUserNotificationCenter.current().delegate = self
        Messaging.messaging().delegate = self
        
        // 通知許可の要求
        requestNotificationAuthorization(application: application)
        
        return true
    }
    
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        print("📲 APNsトークン取得成功: \(deviceToken.map { String(format: "%02.2hhx", $0) }.joined())")
        // Firebase MessagingにAPNsトークンを設定
        Messaging.messaging().apnsToken = deviceToken
    }
    
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("❌ APNsトークン取得失敗: \(error.localizedDescription)")
    }
    
    private func requestNotificationAuthorization(application: UIApplication) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            print("通知の許可: \(granted)")
            guard granted else { return }
            
            DispatchQueue.main.async {
                application.registerForRemoteNotifications()
            }
        }
    }
    
    // MARK: - UNUserNotificationCenterDelegate
    
    // アプリがフォアグラウンド（起動中）の時に通知を受け取った際の処理
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // フォアグラウンドでもバナーなどを表示する
        completionHandler([.banner, .list, .sound, .badge])
    }
    
    // ユーザーが通知をタップした（バックグラウンド含む）際の処理
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        
        let userInfo = response.notification.request.content.userInfo
        print("DEBUG: 通知がタップされました: \(userInfo)")
        
        // Cloud Functionsから送られた data ペイロードの解析
        if let type = userInfo["type"] as? String {
            print("DEBUG: 通知タイプ検知: \(type)")
            
            switch type {
            case "message":
                // メッセージの場合、chatIdを取り出して遷移
                if let chatId = userInfo["chatId"] as? String {
                    print("DEBUG: チャット画面へ遷移 - ID: \(chatId)")
                    NavigationManager.shared.navigate(to: .chat(chatId: chatId))
                }
                
            case "friend_request":
                // フレンド申請の場合
                print("DEBUG: 通知一覧へ遷移")
                NavigationManager.shared.navigate(to: .notificationList)
                
            case "system", "like", "reply":
                // システム通知（全体スケジュール含む）
                // ※ contentIDが "schedule_jp" などの場合もここで処理されます
                print("DEBUG: 通知一覧へ遷移 (System/Like/Reply)")
                NavigationManager.shared.navigate(to: .notificationList)
                
            default:
                break
            }
        }
        
        completionHandler()
    }
    
    // MARK: - MessagingDelegate
    
    // FCMトークンが更新された（または初回取得された）時に呼ばれる
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let token = fcmToken else { return }
        print("✅ FCM Registration Token: \(token)")
        
        // Firestoreへトークンを保存
        saveFCMTokenToFirestore(token: token)
        
        // ▼▼▼ 追加: 全体スケジュールのトピックを購読する ▼▼▼
        // これがないと、Cloud Functionsから送った全体通知が届きません
        Messaging.messaging().subscribe(toTopic: "daily_schedule") { error in
            if let error = error {
                print("❌ トピック購読失敗 (daily_schedule): \(error.localizedDescription)")
            } else {
                print("✅ トピック購読成功: daily_schedule")
            }
        }
        // ▲▲▲ 追加ここまで ▲▲▲
    }
    
    private func saveFCMTokenToFirestore(token: String) {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        
        Firestore.firestore()
            .collection("users").document(userId)
            .collection("tokens").document(token)
            .setData([:]) { error in
                if let error = error {
                    print("🚨 FCMトークンの保存に失敗しました: \(error)")
                } else {
                    print("✅ FCMトークンをサブコレクションに保存しました。")
                }
            }
    }
}
