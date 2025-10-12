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
        
        // 1. AppDelegateを通知関連のdelegateとして設定
        UNUserNotificationCenter.current().delegate = self
        Messaging.messaging().delegate = self
        
        // 2. 通知の許可をユーザーに求める
        requestNotificationAuthorization(application: application)
        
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
            
            // メインスreadでリモート通知の登録を実行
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
    
    // 【★追加】ユーザーが通知をタップした（バックグラウンド含む）際の処理
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        // 通知に含まれるデータを取得
        let userInfo = response.notification.request.content.userInfo
        print("通知がタップされました: \(userInfo)")
        
        // ここに通知タップ時の画面遷移などの処理を実装します
        // 例: 特定の投稿IDがデータに含まれていれば、その詳細画面に遷移させるなど
        // if let postID = userInfo["postID"] as? String {
        //     // postIDを使って画面遷移する処理
        // }
        
        completionHandler()
    }
    
    // MARK: - MessagingDelegate
    
    // FCMトークンが更新されたときに呼ばれる
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let token = fcmToken else { return }
        print("✅ FCM Registration Token: \(token)")
        
        // ★重要: このトークンをFirestoreのユーザー情報に保存する
        saveFCMTokenToFirestore(token: token)
    }
    
    private func saveFCMTokenToFirestore(token: String) {
        // ログイン中のユーザーがいなければ処理を中断
        guard let userId = Auth.auth().currentUser?.uid else {
            print("ユーザーがログインしていないため、FCMトークンの保存をスキップしました。")
            return
        }
        
        // users/{userId}/tokens/{FCMトークン} というパスにドキュメントを作成
        let tokenRef = Firestore.firestore()
            .collection("users").document(userId)
            .collection("tokens").document(token) // トークン自体をドキュメントIDに
        
        // 空のデータをセットしてドキュメントを作成・保存する
        // (ドキュメントIDがトークンなので、フィールドは空でも良い)
        tokenRef.setData([:]) { error in
            if let error = error {
                print("🚨 FCMトークンの保存に失敗しました: \(error)")
            } else {
                print("✅ FCMトークンをサブコレクションに保存しました。")
            }
        }
    }
    }
