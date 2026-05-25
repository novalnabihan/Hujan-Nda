const { onSchedule } = require("firebase-functions/v2/scheduler");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");

initializeApp();

exports.deleteExpiredReports = onSchedule("every 60 minutes", async (event) => {
  const db = getFirestore();
  const now = Timestamp.now();

  // Ambil semua laporan yang sudah expired
  const snapshot = await db
    .collection("reports")
    .where("expiresAt", "<=", now)
    .get();

  if (snapshot.empty) {
    console.log("Tidak ada laporan expired.");
    return;
  }

  // Hapus dalam batch (lebih efisien dari hapus satu-satu)
  const batch = db.batch();
  snapshot.docs.forEach((doc) => batch.delete(doc.ref));
  await batch.commit();

  console.log(`Berhasil hapus ${snapshot.size} laporan expired.`);
});