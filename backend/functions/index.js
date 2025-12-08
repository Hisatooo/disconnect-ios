// Firebase Functions v2モジュールをインポート
const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");
const logger = require("firebase-functions/logger");

// Firebase Admin SDKを初期化
initializeApp();

/**
 * Firestoreの 'chats/{chatId}/messages/{messageId}' に
 * 新しいメッセージが作成されたときにトリガーされる関数 (v2)
 */
exports.sendNewMessageNotification = onDocumentCreated(
    "chats/{chatId}/messages/{messageId}",
    async (event) => {
      const newMessage = event.data.data();
      if (!newMessage) return;

      const senderId = newMessage.senderId;
      const senderName = newMessage.senderName || "誰か";
      const messageText = newMessage.text;
      const chatId = event.params.chatId;

      const chatDoc = await getFirestore()
          .collection("chats").doc(chatId).get();
      if (!chatDoc.exists) {
        logger.log("チャットドキュメントが見つかりません:", chatId);
        return;
      }
      const memberIds = chatDoc.data().members;

      const recipientId = memberIds.find((id) => id !== senderId);
      if (!recipientId) {
        logger.log("受信者が見つかりません。");
        return;
      }

      const tokensSnapshot = await getFirestore()
          .collection("users").doc(recipientId)
          .collection("tokens").get();

      if (tokensSnapshot.empty) {
        logger.log("受信者のFCMトークンが1つも見つかりません:", recipientId);
        return;
      }

      const recipientTokens = tokensSnapshot.docs.map((doc) => doc.id);

      // メッセージ通知のペイロード作成
      // chatId を contentID としても送信し、アプリ側の処理を統一します
      const message = {
        tokens: recipientTokens,
        notification: {
          title: `${senderName}さんから新着メッセージ`,
          body: messageText,
        },
        data: {
          type: "message",
          contentID: chatId, // アプリ側で統一的にアクセスできるよう contentID にも入れる
          chatId: chatId,
          // 後方互換のため残す
        },
        // iOS用設定 (APNs)
        apns: {
          payload: {
            aps: {
              sound: "default",
              badge: 1,
            },
          },
        },
      };

      try {
        const response = await getMessaging().sendEachForMulticast(message);

        if (response.failureCount > 0) {
          response.responses.forEach((resp, idx) => {
            if (!resp.success) {
              logger.error(
                  `[Message] 送信失敗 (Token: ${recipientTokens[idx]}):`,
                  resp.error,
              );
            }
          });
        }

        logger.log(
            "メッセージ通知送信完了:",
            `成功: ${response.successCount}件, 失敗: ${response.failureCount}件`,
        );
      } catch (error) {
        logger.error("メッセージ通知の送信処理でエラーが発生:", error);
      }
    },
);

/**
 * Firestoreの 'users/{userId}/notifications/{notificationId}' に
 * 通知ドキュメントが作成されたときにトリガーされる関数
 */
exports.sendAppNotification = onDocumentCreated(
    "users/{userId}/notifications/{notificationId}",
    async (event) => {
      const notificationData = event.data.data();
      const recipientId = event.params.userId;

      if (!notificationData) {
        logger.log("通知データが空です。");
        return;
      }

      let title = notificationData.abstract;
      const body = notificationData.main;
      const type = notificationData.type || "system";
      const senderName = notificationData.senderName || "誰か";

      // 遷移先ID (contentID) の取得
      const contentID = notificationData.contentID || "";

      // タイトルの自動補完
      if (!title) {
        switch (type) {
          case "message":
            title = `${senderName}さんからメッセージ`;
            break;
          case "friend_request":
            title = "フレンド申請";
            break;
          case "like":
            title = "いいねされました";
            break;
          case "reply":
            title = "返信がありました";
            break;
          case "system":
            title = "お知らせ";
            break;
          case "global_lock":
            title = "アプリ利用制限のお知らせ";
            break;
          default:
            title = "新着通知";
        }
      }

      const tokensSnapshot = await getFirestore()
          .collection("users").doc(recipientId)
          .collection("tokens").get();

      if (tokensSnapshot.empty) {
        logger.log("FCMトークンが見つかりません:", recipientId);
        return;
      }

      const recipientTokens = tokensSnapshot.docs.map((doc) => doc.id);

      const soundSetting = notificationData.withsound ? "default" : undefined;

      // データペイロードの構築
      // contentIDを必須としつつ、将来のロック機能用パラメータも含める
      const dataPayload = {
        type: type,
        notificationId: event.params.notificationId,
        senderUid: notificationData.senderUid || "",
        contentID: contentID, // ここで送信
        // アプリロック機能用のパラメータがあれば含める (文字列に変換して送信)
        lockDuration: notificationData.lockDuration ?
          String(notificationData.lockDuration) : "",
        scheduledTime: notificationData.scheduledTime ?
          String(notificationData.scheduledTime) : "",
      };

      const message = {
        tokens: recipientTokens,
        notification: {
          title: title,
          body: body,
        },
        data: dataPayload,
        // iOS用設定 (APNs)
        apns: {
          payload: {
            aps: {
              sound: soundSetting,
              badge: 1,
            },
          },
        },
      };

      try {
        const response = await getMessaging().sendEachForMulticast(message);

        if (response.failureCount > 0) {
          response.responses.forEach((resp, idx) => {
            if (!resp.success) {
              logger.error(
                  `[AppNotification] 送信失敗 (Token: ${recipientTokens[idx]}):`,
                  resp.error,
              );
            }
          });
        }

        logger.log(
            "アプリ通知送信完了:",
            `成功: ${response.successCount}件, 失敗: ${response.failureCount}件`,
        );
      } catch (error) {
        logger.error("アプリ通知の送信処理でエラーが発生:", error);
      }
    },
);
