import UIKit
import FirebaseCore
import FirebaseMessaging
import UserNotifications
import FirebaseAuth
import FirebaseFirestore

// --- プロトコル準拠をクラス宣言に集約 ---
class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate {
    
    // MARK: - UIApplicationDelegate
    
    // アプリの起動が完了したときに呼ばれるメソッド
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        // Firebaseの初期化
        FirebaseApp.configure()
        
        // --- 通知関連の初期設定 ---
        
        // 1. 通知の許可をユーザーに求める
        requestNotificationAuthorization(application: application)
        
        // 2. AppDelegateを通知関連のdelegateとして設定
        UNUserNotificationCenter.current().delegate = self
        Messaging.messaging().delegate = self
        
        return true
    }
    
    // APNs (Apple Push Notification service) にデバイスが正常に登録されたときに呼ばれる
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        // APNsトークンをFCMに設定する
        Messaging.messaging().apnsToken = deviceToken
    }
    
    // 通知の許可をリクエストする
    private func requestNotificationAuthorization(application: UIApplication) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            print("通知の許可: \(granted)")
            guard granted else { return }
            
            // メインスレッドでリモート通知の登録を実行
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
        // バナー、リスト、サウンド、バッジで通知を表示する
        completionHandler([.banner, .list, .sound, .badge])
    }
    
    // MARK: - MessagingDelegate
    
    // FCMトークンが更新されたときに呼ばれる
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let token = fcmToken else { return }
        print("FCM Registration Token: \(token)")
        
        // ★重要: このトークンをFirestoreのユーザー情報に保存する
        saveFCMTokenToFirestore(token: token)
    }
    
    // FCMトークンをFirestoreのユーザー情報に保存する（実装例）
    private func saveFCMTokenToFirestore(token: String) {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        let userDocRef = Firestore.firestore().collection("users").document(userId)
        
        // "fcmToken" というフィールドにトークンを保存（または更新）する
        userDocRef.setData(["fcmToken": token], merge: true) { error in
            if let error = error {
                print("FCMトークンの保存に失敗しました: \(error)")
            } else {
                print("FCMトークンをFirestoreに保存しました。")
            }
        }
    }
}

