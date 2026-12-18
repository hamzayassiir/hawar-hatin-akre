const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

exports.notifyAllOnBloodRequest = onDocumentCreated(
  "blood_requests/{docId}",
  async (event) => {
    const data = event.data?.data();
    if (!data) return;

    const blood = data.blood || "خوێن";
    const hospital = data.hospital || "نەخۆشخانە";
    const area = data.area || "ئاکرێ";

    const message = {
      topic: "blood_alerts_akre",
      notification: {
        title: `🩸 داواکاریی بەپەلەی خوێن (${blood})`,
        body: `پێویستمان بە گرووپی ${blood} هەیە لە ${hospital} - ${area}. تکایە هاوکار بە!`,
      },
      android: {
        priority: "high",
        notification: {
          sound: "default",
          channelId: "high_importance_channel",
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
            badge: 1,
          },
        },
      },
      data: {
        type: "blood_request",
        docId: event.params.docId,
        blood: String(blood),
      },
    };

    try {
      const response = await admin.messaging().send(message);
      console.log("Blood alert sent successfully:", response);
    } catch (error) {
      console.error("Error sending blood alert:", error);
    }
  }
);