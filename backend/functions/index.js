/**
 * index.js - Firebase Cloud Functions
 * * 依存ライブラリ:
 * npm install firebase-functions firebase-admin luxon
 */

const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {onRequest} = require("firebase-functions/v2/https");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");
const logger = require("firebase-functions/logger");
const {DateTime} = require("luxon");

// Firebase Admin SDKを初期化
initializeApp();

// Firestoreインスタンスを保持
const db = getFirestore();

/**
 * ----------------------------------------------------------------------
 * 既存関数 1: チャットメッセージ通知
 * Firestoreの 'chats/{chatId}/messages/{messageId}' トリガー
 * ----------------------------------------------------------------------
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

      const chatDoc = await db.collection("chats").doc(chatId).get();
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

      const tokensSnapshot = await db.collection("users").doc(recipientId)
          .collection("tokens").get();

      if (tokensSnapshot.empty) {
        logger.log("受信者のFCMトークンが1つも見つかりません:", recipientId);
        return;
      }

      const recipientTokens = tokensSnapshot.docs.map((doc) => doc.id);

      // メッセージ通知のペイロード作成
      const message = {
        tokens: recipientTokens,
        notification: {
          title: `${senderName}さんから新着メッセージ`,
          body: messageText,
        },
        data: {
          type: "message",
          contentID: chatId,
          chatId: chatId,
        },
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
            "メッセージ通知送信完了: " +
          `成功 ${response.successCount}件, 失敗 ${response.failureCount}件`,
        );
      } catch (error) {
        logger.error("メッセージ通知の送信処理でエラーが発生:", error);
      }
    },
);

/**
 * ----------------------------------------------------------------------
 * 既存関数 2: アプリ内通知 (System, Like, etc.)
 * Firestoreの 'users/{userId}/notifications/{notificationId}' トリガー
 * ----------------------------------------------------------------------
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

      const tokensSnapshot = await db.collection("users").doc(recipientId)
          .collection("tokens").get();

      if (tokensSnapshot.empty) {
        logger.log("FCMトークンが見つかりません:", recipientId);
        return;
      }

      const recipientTokens = tokensSnapshot.docs.map((doc) => doc.id);
      const soundSetting = notificationData.withsound ? "default" : undefined;

      const dataPayload = {
        type: type,
        notificationId: event.params.notificationId,
        senderUid: notificationData.senderUid || "",
        contentID: contentID,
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
            "アプリ通知送信完了: " +
          `成功 ${response.successCount}件, 失敗 ${response.failureCount}件`,
        );
      } catch (error) {
        logger.error("アプリ通知の送信処理でエラーが発生:", error);
      }
    },
);

/**
 * ----------------------------------------------------------------------
 * 新規関数: 全体ロックのスケジュール自動更新 (Topic通知付き)
 * Body または Query からパラメータを受け取る。なければエラーにする。
 * ----------------------------------------------------------------------
 */
exports.updateDailySchedule = onRequest(
    {
      region: "asia-northeast1",
      timeoutSeconds: 60,
      memory: "256MiB",
    },
    async (req, res) => {
      // 1. デバッグログ
      logger.info("Request Query:", req.query);
      logger.info("Request Body:", req.body);

      // 2. パラメータの取得
      const region = req.query.region || req.body.region;
      const timezone = req.query.timezone || req.body.timezone;

      // パラメータがない場合のエラー処理
      if (!region || !timezone) {
        logger.error("Missing parameters. Input was:", {
          query: req.query,
          body: req.body,
        });
        res.status(400).send("Bad Request: Missing 'region' or 'timezone'");
        return;
      }

      logger.info(
          `Starting schedule update for Region: ${region}, ` +
          `Timezone: ${timezone}`,
      );

      try {
        const now = DateTime.now().setZone(timezone);

        if (!now.isValid) {
          throw new Error(`Invalid timezone: ${timezone}`);
        }

        // 3. ロック時間の生成
        const startHour = Math.floor(Math.random() * (22 - 18 + 1)) + 18;
        const startMinute = Math.floor(Math.random() * 60);
        const durationMinutes = 60;

        const lockStart = now.set({
          hour: startHour,
          minute: startMinute,
          second: 0,
          millisecond: 0,
        });
        const lockEnd = lockStart.plus({minutes: durationMinutes});

        // 【修正点1】アプリ表示開始時間を「今すぐ(now)」に変更
        // これで朝の通知直後にアプリを開いても予定が表示されます
        const notificationTime = now;

        // 4. Firestoreへの書き込み
        const docId = `schedule_${region}`;

        const data = {
          region: region,
          targetDate: now.toFormat("yyyy-MM-dd"),
          notificationTime: notificationTime.toJSDate(),
          lockStartTime: lockStart.toJSDate(),
          lockEndTime: lockEnd.toJSDate(),
          updatedAt: FieldValue.serverTimestamp(),
        };

        await db.collection("config").doc(docId).set(data);

        // 5. FCM Topic Messaging 送信処理
        const topicName = "daily_schedule";
        const message = {
          topic: topicName,
          notification: {
            title: "一斉デトックスの予定",
            // 【修正点2】通知文面を「XX:XXから開始です」に変更
            // now ではなく lockStart の時間を表示します
            body: `今日のデトックスは ${lockStart.toFormat("HH:mm")} ` +
                  "から開始です。準備しましょう！",
          },
          data: {
            type: "system",
            contentID: docId,
            click_action: "FLUTTER_NOTIFICATION_CLICK",
          },
          apns: {
            payload: {
              aps: {
                sound: "default",
                badge: 1,
              },
            },
          },
        };

        await getMessaging().send(message);
        logger.info(`Topic message sent to ${topicName}`);

        // 完了ログ
        logger.info(
            `Schedule updated for ${region} (${timezone}): ` +
          `${lockStart.toISO()}`,
        );
        res.status(200).send(`Success: Updated ${docId}`);
      } catch (error) {
        logger.error("Error updating schedule:", error);
        res.status(500).send(`Internal Server Error: ${error.message}`);
      }
    },
);
