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
      // ... (前半部分は変更なし) ...
      const newMessage = event.data.data();
      const senderId = newMessage.senderId;
      const senderName = newMessage.senderName;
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

      // --- ▼ここからが変更部分▼ ---

      // 5. 受信者の'tokens'サブコレクションから全てのトークンドキュメントを取得
      const tokensSnapshot = await getFirestore()
          .collection("users").doc(recipientId)
          .collection("tokens").get();

      if (tokensSnapshot.empty) {
        logger.log("受信者のFCMトークンが1つも見つかりません:", recipientId);
        return;
      }

      // 取得したドキュメントID（＝FCMトークン）をリストに格納
      const recipientTokens = tokensSnapshot.docs.map((doc) => doc.id);

      // --- ▲ここまでが変更部分▲ ---

      // 6. プッシュ通知のペイロードを作成
      const payload = {
        notification: {
          title: `${senderName}さんから新着メッセージ`,
          body: messageText,
          sound: "default",
          badge: "1",
        },
        data: {
          chatId: chatId,
        },
      };

      // 7. 取得した全てのトークン宛にプッシュ通知を送信
      try {
        // sendToDeviceではなく、複数のトークンに送れるsendMulticastを使用
        const response = await getMessaging().sendEachForMulticast({
          tokens: recipientTokens,
          notification: payload.notification,
          data: payload.data,
        });
        logger.log(
            "プッシュ通知を正常に送信しました:",
            `${response.successCount}件成功`,
        );
      } catch (error) {
        logger.error("プッシュ通知の送信に失敗しました:", error);
      }
    },
);
