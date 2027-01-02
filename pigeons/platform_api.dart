// The typed interface between Dart and the Kotlin code in android/app.
// See docs/adr/0012-native-code-in-the-app-module.md.
//
// Regenerate after editing:
//   dart run pigeon --input pigeons/platform_api.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/core/platform/platform_api.g.dart',
    dartOptions: DartOptions(),
    kotlinOut: 'android/app/src/main/kotlin/com/pursoth/loopd/bridge/PlatformApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.pursoth.loopd.bridge'),
    dartPackageName: 'loopd',
  ),
)
/// Keys protected by the Android Keystore (ADR 0009).
///
/// Errors are reported as `PlatformException`s whose `code` is one of:
/// `key_missing`, `key_corrupt`, `keystore_unavailable`.
@HostApi()
abstract class KeyStoreApi {
  /// Returns the 32-byte database key.
  ///
  /// When no key has been stored yet, a new one is created only if
  /// [createIfMissing] is true; otherwise the call fails with `key_missing`.
  /// Runs on one background thread, so Keystore calls never overlap.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  Uint8List databaseKey(bool createIfMissing);
}

/// How a background job run ended (ADR 0013).
enum JobOutcome {
  /// The job finished its work.
  done,

  /// The job saved its progress and stopped early because it was asked to;
  /// it continues from that point the next time it runs.
  stopped,

  /// The job cannot finish, or its kind is unknown. It is not retried.
  failed,
}

/// The result of one job run. [detail] holds safe fields only, such as
/// `step=412/900`, never personal data.
class JobResult {
  JobResult({required this.outcome, required this.detail});

  JobOutcome outcome;
  String detail;
}

/// Called by the Dart side of an engine about background work and the
/// single database writer (ADR 0013).
@HostApi()
abstract class BackgroundHostApi {
  /// The app's own engine calls this before opening the database. It
  /// returns once this engine is the only writer. A background job that is
  /// writing is first asked to stop at its next checkpoint; the job then
  /// continues in this engine.
  @async
  void acquireWriter();

  /// The database is open and this engine can run jobs.
  void engineReady();

  /// The database could not be opened; [code] is the `AppException` code.
  void engineFailed(String code);
}

/// Called by Kotlin to run background jobs in a Dart engine (ADR 0013).
@FlutterApi()
abstract class BackgroundJobApi {
  /// Runs the job [kind]. [runId] names this run, and [attempt] counts the
  /// earlier runs of the same work. [payload] is what the job is about, for
  /// the few jobs that need it: ids and codes only, never personal data,
  /// because WorkManager keeps it unencrypted.
  @async
  JobResult runJob(String runId, String kind, int attempt, String? payload);

  /// Asks the run [runId] to save its progress and stop at its next
  /// checkpoint. Its `runJob` call then returns [JobOutcome.stopped].
  void stopJob(String runId);
}

/// A folder picked with the system folder picker, kept with permanent access.
class BackupFolderInfo {
  BackupFolderInfo({required this.uri, required this.name});

  /// The tree URI, kept to write there later.
  String uri;

  /// What to show, such as "Drive › Loopd backups".
  String name;
}

/// One backup run to write (ADR 0011).
class BackupRequest {
  BackupRequest({
    required this.runId,
    required this.folderUri,
    required this.databasePath,
    required this.databaseKeyHex,
    required this.createdAt,
    required this.appVersion,
    required this.schemaVersion,
    required this.fileIds,
  });

  String runId;
  String folderUri;

  /// The encrypted database copy (`sqlcipher_export` under a fresh key).
  String databasePath;

  /// That copy's key; it travels only inside the encrypted manifest.
  String databaseKeyHex;
  int createdAt;
  String appVersion;
  int schemaVersion;

  /// The stored files the database refers to: tickets and Vault documents
  /// (ADR 0010). Each is decrypted
  /// and sealed straight into the backup; one missing or unreadable on the
  /// phone is left out.
  List<String> fileIds;
}

/// What a run wrote.
class BackupWritten {
  BackupWritten({required this.indexName, required this.files, required this.totalBytes});

  String indexName;
  List<String> files;
  int totalBytes;
}

/// A backup found in a folder, from its file names (no passphrase needed).
class FoundBackupInfo {
  FoundBackupInfo({required this.indexName, required this.runId, required this.parts, required this.totalBytes});

  String indexName;

  /// Starts with the local date and time it was made: `20261115-020000-4f2a`.
  String runId;
  int parts;
  int totalBytes;
}

/// What an unlocked backup says about itself.
class OpenedBackupInfo {
  OpenedBackupInfo({
    required this.runId,
    required this.createdAt,
    required this.appVersion,
    required this.schemaVersion,
    required this.parts,
  });

  String runId;
  int createdAt;
  String appVersion;
  int schemaVersion;
  int parts;
}

/// Encrypted backups (ADR 0011). Errors are `PlatformException`s whose `code`
/// is one of: `not_set_up`, `wrong_passphrase`, `keystore_unavailable`,
/// `folder_lost`, `out_of_space`, `write_failed`, `verify_failed`,
/// `not_a_backup`, `cancelled`.
@HostApi()
abstract class BackupApi {
  /// Opens the system folder picker; null when nothing was picked.
  @async
  BackupFolderInfo? pickFolder();

  /// Whether Loopd can still write to [folderUri].
  bool canWrite(String folderUri);

  /// Makes the backup key, wrapped by the Keystore and by [passphrase]
  /// (Argon2id, about a second).
  @async
  void setUp(String passphrase);

  /// Whether a backup key exists on this phone.
  bool isSetUp();

  /// Writes the parts, then the index.
  @async
  BackupWritten writeBackup(BackupRequest request);

  /// The weekly backup (ADR 0011): plans a run one part at a time, from the
  /// same database copy, replacing any run in progress. Its
  /// `databaseKeyHex` is left empty: the key is kept only by Dart, in the
  /// encrypted database, until [finishRun]. Returns how many parts it has.
  @async
  int startRun(BackupRequest request);

  /// Writes the next part of [runId]; returns how many are left. A part a
  /// stopped execution left half written is written again. Fails with
  /// `run_lost` when the run cannot carry on.
  @async
  int writeNextPart(String runId);

  /// Writes the run's index, last, with the database copy's key inside it.
  @async
  BackupWritten finishRun(String runId, String databaseKeyHex);

  /// Forgets the run's record once Dart has recorded the run.
  @async
  void endRun();

  /// Gives up the run [runId]: removes its files and its record. A record
  /// of any other run is only forgotten, its files left alone.
  @async
  void abandonRun(String runId);

  /// Schedules the weekly backup's check (daily, only while the phone is
  /// charging) when [on], or cancels it.
  void scheduleWeekly(bool on);

  /// Reads the backup in [indexName] back and checks every part.
  @async
  void verifyBackup(String folderUri, String indexName);

  /// Removes [names] from the folder; files already gone are fine.
  @async
  void deleteFiles(String folderUri, List<String> names);

  /// The backups in [folderUri], newest first.
  @async
  List<FoundBackupInfo> listBackups(String folderUri);

  /// Unlocks [indexName] with [passphrase] (Argon2id, about a second) and
  /// reads its manifest. Fails with `wrong_passphrase` or `not_a_backup`.
  /// The unlocked backup is kept for the next two calls.
  @async
  OpenedBackupInfo openBackup(String folderUri, String indexName, String passphrase);

  /// Reads every part of the opened backup back and checks it.
  @async
  void verifyOpenedBackup();

  /// Writes the opened backup's database copy to [targetPath] and returns
  /// that copy's key (hex).
  @async
  String extractOpenedDatabase(String targetPath);

  /// Puts the opened backup's stored files (tickets and Vault documents)
  /// into this phone's file store, encrypted with this phone's key, once its
  /// database has passed its checks. Returns how many. Forgets the unlocked
  /// backup afterwards. A backup made before files were backed up has none.
  @async
  int restoreOpenedFiles();

  /// Starts Loopd again, so a restored database is switched in at start-up.
  void restartApp();

  /// Changes the passphrase after checking [current]: a new backup key,
  /// wrapped by [next]. Fails with `wrong_passphrase`.
  @async
  void changePassphrase(String current, String next);

  /// Asks the phone's owner to confirm with fingerprint, face or the phone's
  /// PIN. True once confirmed; false when cancelled.
  @async
  bool confirmOwner(String title, String subtitle);

  /// A forgotten passphrase: wraps the same backup key with [next]. Allowed
  /// only within two minutes of [confirmOwner]; otherwise `cancelled`.
  @async
  void resetPassphrase(String next);
}

/// The phone's own owner check and the app's window (ADR 0009: these guard
/// opening the app; they are not the encryption).
@HostApi()
abstract class DeviceApi {
  /// Whether the phone has a fingerprint, face or screen lock Loopd can ask for.
  bool canCheckOwner();

  /// Asks for fingerprint, face or the phone's PIN. True once it passes;
  /// false when cancelled or it fails.
  @async
  bool checkOwner(String title, String subtitle);

  /// Hides Loopd in recent apps and blocks screenshots while [private] is
  /// true (owner, 21 Nov 2026: only while App lock is on).
  void setPrivateWindow(bool private);

  /// Turns the screen to full brightness while [full] is true, for Show
  /// ticket (mockup T6); false gives the phone's own brightness back.
  void setFullBrightness(bool full);

  /// Today shows its data for the first time since Loopd was opened: logs
  /// how long it took.
  void todayReady();

  /// The festival whose opening screen plays now, as in `assets/openings/`:
  /// when Loopd is opened from its icon on that day, else null (ADR 0027).
  String? festivalOpening();
}

/// Whether Loopd may read SMS (proposal section 5).
enum SmsAccess {
  /// Allowed: SMS can be read and new ones are picked up.
  granted,

  /// Not allowed yet. A build installed from a file is refused the first
  /// time until "Allow restricted settings" is turned on (ADR 0007).
  denied,

  /// This build never reads SMS: the store build has no SMS permission
  /// (ADR 0017), and iOS has no SMS inbox.
  unavailable,
}

/// One message from the phone's SMS inbox, from a business sender. Messages
/// from phone numbers never leave Kotlin.
class InboxSms {
  InboxSms({required this.id, required this.address, required this.body, required this.receivedAt});

  /// The inbox's own row id, to read on from where the last read stopped.
  int id;

  /// The sender, such as `AD-HDFCBK-S`.
  String address;
  String body;

  /// When it arrived, in milliseconds since 1970 (UTC).
  int receivedAt;
}

/// Reading bank SMS on this phone (proposal section 5, ADR 0007). Only the
/// personal build declares the SMS permissions.
@HostApi()
abstract class SmsApi {
  SmsAccess smsAccess();

  /// Asks Android for SMS access and returns the answer. Android may refuse
  /// without asking, for restricted settings.
  @async
  SmsAccess requestSmsAccess();

  /// Opens Loopd's page in the phone's Settings, where "Allow restricted
  /// settings" is.
  void openAppInfo();

  /// How many business messages arrived after [sinceMillis].
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  int countInbox(int sinceMillis);

  /// Up to [limit] business messages that arrived after [sinceMillis], or at
  /// [sinceMillis] with a row id above [afterId], oldest first.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  List<InboxSms> readInbox(int sinceMillis, int afterId, int limit);
}

/// What a payment notification is about (screens N1 to N5): its circle,
/// colour and buttons.
enum NoticeTone {
  /// Ready, with its shop's category: Looks Good, Review, Delete.
  ready,

  /// Needs the owner's answer: Review, and [PaymentNotice.answer] if it has one.
  review,

  // Not spending: Dismiss, Review.
  moneyIn,
  cash,
  transfer,
  cardBill,
}

/// A button that works without opening Loopd. Review opens Loopd instead.
enum NoticeAction {
  looksGood,
  delete,
  dismiss,

  /// "Yes, self transfer": nothing is saved, as in the app (owner, 3 Dec 2026).
  selfTransfer,
}

/// One payment notification.
class PaymentNotice {
  PaymentNotice({
    required this.id,
    required this.version,
    required this.tone,
    required this.title,
    required this.text,
    required this.status,
    required this.at,
    this.answer,
  });

  /// The inbox item's id; for a self transfer or card bill, the money-out one.
  String id;

  /// Changes whenever what it says or is about changes. A button carries it
  /// back, so it only acts on what was shown.
  String version;
  NoticeTone tone;

  /// The amount, then the shop, such as "₹180 · Chai Kings". The only part
  /// shown on a lock screen that hides sensitive content.
  String title;

  /// Where the money is from, such as "Kiwi ••4417 · Credit Card".
  String text;

  /// The category, the question, or "Not spending".
  String status;

  /// When the message arrived, in milliseconds since 1970 (UTC).
  int at;

  /// For a [NoticeTone.review] one: the answer it can give without opening
  /// Loopd, shown before Review. Only "Is this you?" has one (owner, 3 Dec
  /// 2026).
  NoticeAction? answer;
}

/// What is still to be set up for payment notifications on this phone. Each
/// is asked once.
enum NoticeSetup {
  /// Nothing, or this build has none.
  none,

  /// Android's own question, to allow notifications.
  permission,

  /// The owner has just allowed them in Loopd. Some phones still keep them
  /// off the lock screen, and Android has no question for that, so Loopd
  /// explains it and offers the phone's settings. Never for someone who had
  /// already allowed them.
  lockScreen,
}

/// A payment notification that is showing now.
class ShownNotice {
  ShownNotice({required this.id, required this.version});

  String id;
  String version;
}

/// Payment notifications (ADR 0008, proposal section 5). Only the personal
/// build has them, because only it reads SMS. Android's question to allow
/// notifications is asked here for the journey reminders too, in both builds.
@HostApi()
abstract class NoticeApi {
  /// What to ask next, if anything.
  NoticeSetup nextSetup();

  /// Shows Android's question, and returns once it is answered.
  @async
  void askPermission();

  /// The lock screen was explained; it is not explained again.
  void lockScreenExplained();

  /// Opens Loopd's notifications in the phone's settings.
  void openSettings();

  /// Whether Android shows Loopd's notifications now (Set up Loopd, 31b).
  bool allowed();

  /// The payment notifications showing now; a swiped-away one is not.
  List<ShownNotice> shown();

  /// Shows [notices], oldest first. With [onlyIfShown], one that is no longer
  /// showing is left away, so a swiped one never comes back by itself.
  void show(List<PaymentNotice> notices, bool onlyIfShown);

  void cancel(List<String> ids);

  /// What a notification opened Loopd for: an item's id, or `inbox` for the
  /// Review Inbox. Null when none did, and once it has been read.
  String? takeOpened();
}

/// Text shared to Loopd from another app, or chosen with "Save to Loopd" in
/// a text-selection menu (Phase 7, part 4).
class SharedTextInfo {
  SharedTextInfo({required this.text, required this.selected});

  String text;

  /// Chosen with "Save to Loopd" in a text-selection menu, not shared.
  bool selected;
}

/// Text shared to Loopd from another app, such as a forwarded bank message,
/// and text the owner shares from Loopd.
@HostApi()
abstract class ShareApi {
  /// The text shared or selected last. Null when there is none, and once it
  /// has been read. It is kept in memory only.
  SharedTextInfo? takeText();

  /// Whether "Add expense" in the icon's menu was tapped. True once.
  bool takeAddExpense();

  /// Whether "Speak" in the icon's menu or the quick settings tile was
  /// tapped. True once.
  bool takeSpeak();

  /// Opens Android's share sheet with [text], such as a lending statement.
  /// Loopd sends nothing itself.
  void shareText(String text);

  /// Export logs (mockup 10h): opens Android's share sheet with [text] as a
  /// plain text file called [name]. The file sits in Loopd's private cache,
  /// which only the app picked is let read, until the next share or start.
  void shareTextFile(String name, String text);

  /// The owner's own UPI QR (mockup 36e): the same with a PNG picture, and
  /// [text] beside it for the apps that take both.
  void sharePicture(String name, Uint8List png, String text);

  /// Share Loopd Tester (mockup 32): the same with the tester app's APK,
  /// packed inside the personal build. False when this build has none.
  @async
  bool shareTesterApp();

  /// Copies [text] as it is. A [private] one, such as a phone number, is
  /// hidden in the preview Android shows.
  void copyText(String text, bool private);

  /// The menu on Loopd's icon: "Add expense", then "Copy LinkedIn" and "Copy
  /// GitHub", each only while it has a link (Phase 12, part 2). Android keeps these two links
  /// itself, outside Loopd's encryption.
  void setCopyLinks(String? linkedIn, String? gitHub);

  /// Opens [page] in the app [packageName], or just that app when it doesn't
  /// know such a page, or [page] in the browser when it is not installed
  /// (Phase 12, part 3). False when nothing could be opened.
  bool openApp(String packageName, String page);

  /// The apps in the phone's app drawer, without Loopd: each package by its
  /// name there.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  Map<String, String> apps();

  /// Opens an app of [apps]. False when it can't be opened.
  bool startApp(String packageName);
}

/// A ticket or Vault file kept encrypted on the phone (ADR 0010, proposal
/// section 7).
class StoredFileInfo {
  StoredFileInfo({required this.id, required this.kind, required this.pages, required this.bytes, this.name});

  /// 32 hex characters; the encrypted file's name.
  String id;

  /// pdf or image.
  String kind;

  /// A PDF's pages; 1 for a photo.
  int pages;

  /// The original file's size.
  int bytes;

  /// The picked or shared file's own name, such as passport-scan.pdf, when
  /// Android gives one: only to show it and fill in the Vault's Name box.
  /// Kept in memory only; never stored or logged.
  String? name;
}

/// What was shared into Loopd as a file: the file, or why it could not be
/// kept.
class SharedFileInfo {
  SharedFileInfo({this.file, this.failure});

  StoredFileInfo? file;

  /// unsupported, too_big, unreadable or keystore_unavailable.
  String? failure;
}

/// Ticket PDFs and photos, encrypted with Tink streaming under a key the
/// Keystore wraps (ADR 0009, 0010). Android only. Failures are FlutterErrors
/// with the codes above, or missing.
@HostApi()
abstract class FileApi {
  /// Android's file picker for a PDF or a photo; the file is encrypted into
  /// Loopd at once. Null when nothing was picked. Tickets and the Vault both
  /// use it.
  @async
  StoredFileInfo? pickTicketFile();

  /// The phone's camera app, for a photo for the Vault (mockup V4). The
  /// photo comes back through a private link to Loopd's cache, is encrypted
  /// into Loopd at once and the plain copy deleted. Loopd asks for no camera
  /// permission. Null when no photo was taken.
  @async
  StoredFileInfo? takePhoto();

  /// The file shared into Loopd last, once. Kept in memory only.
  SharedFileInfo? takeSharedFile();

  /// A file's pages as PNG images [widthPx] wide (a PDF, through Android's
  /// renderer and a temporary copy that is deleted at once), or a photo as
  /// it is.
  @async
  List<Uint8List> openFile(String id, int widthPx);

  /// The text of every page of stored PDF [id], through Android's own PDF
  /// reader (page text since Android 15) and a temporary copy that is
  /// deleted at once (Phase 11, part 1). Empty for a scan with no text;
  /// null for a photo. Nothing leaves the phone.
  @async
  String? readPdfText(String id);

  /// Deletes every stored file but [ids], and any temporary copies.
  @async
  void keepOnly(List<String> ids);

  /// Share (mockup V7, in place of Export a copy; owner, 11 Dec 2026): a
  /// readable copy, named [name] with the file's own type, handed to the app
  /// the owner picks in Android's share sheet. The copy sits in Loopd's
  /// private cache, which only that app is let read, until the next share
  /// or the next start. Loopd sends it nowhere itself. False when there is
  /// no screen to share from.
  @async
  bool shareFile(String id, String name);
}

/// Picks a person from the phone's contacts, with no contacts permission.
@HostApi()
abstract class ContactApi {
  /// The name picked; null when none was, or the phone has no contacts app.
  @async
  String? pickName();
}

/// Speech into words, through the phone's speech app (Google's), online.
@HostApi()
abstract class VoiceApi {
  /// Listens in [language], such as "ta-IN", through short pauses, until it
  /// is quiet for about three seconds or [stop]. Gives what was heard, the best
  /// reading first, then others it may have been; none when nothing was. Asks for the microphone the first time. Fails with
  /// "no_speech_app", "mic_blocked", "no_internet" or "failed".
  @async
  List<String> listen(String language);

  /// Ends [listen] with the words so far.
  void stop();

  /// Ends [listen] with nothing.
  void cancel();
}

/// What is heard while [VoiceApi.listen] runs.
@FlutterApi()
abstract class VoiceWordsApi {
  /// All the words so far.
  void onWords(String text);

  /// How loud it is, 0 to 1.
  void onLevel(double level);
}

/// One detail on the ticket notification, such as "Coach" and "S7".
class JourneyCell {
  JourneyCell({required this.label, required this.value});

  String label;
  String value;
}

/// A saved ticket, for its notification (proposal section 7, mockups T8 and
/// 29p): a train or bus 15 minutes before it leaves, a show 30 minutes before
/// it starts. Dart says what it shows; Kotlin works out when, in the phone's
/// time zone.
class JourneyNotice {
  JourneyNotice({
    required this.tripId,
    required this.train,
    required this.date,
    required this.departMinute,
    required this.departText,
    required this.kicker,
    required this.route,
    required this.detail,
    required this.cells,
    this.reference,
    this.conductor,
    this.show,
    required this.version,
  });

  String tripId;

  /// A train, or a bus.
  bool train;

  /// The day it leaves, yyyy-mm-dd, and when, in minutes after midnight.
  String date;
  int departMinute;

  /// The departure time as tickets print it: "23:30".
  String departText;

  /// "TRAIN 12653" or "BUS · TNSTC 700A".
  String kicker;

  /// "MS → TPJ · 23:30".
  String route;

  /// The line under the route, such as "Thu 10 Dec · SL".
  String detail;

  /// The ticket's details: up to two, such as the coach and berth, or a
  /// show's screen, seats and class.
  List<JourneyCell> cells;

  /// The PNR or the bus ticket's reference, in the ticket's third cell.
  JourneyCell? reference;

  /// A bus conductor's phone, digits only, from the travel-day SMS: the
  /// ticket then has the call button (mockup 29p).
  String? conductor;

  /// `bookMyShow` or `district` for a show; null for a train or bus.
  String? show;

  /// Changes whenever anything above changes.
  String version;
}

/// A planned trip's Book by reminder (mockup T9): one notification on its
/// Book by day, at the time booking opens or the time picked with Remind me
/// at. Dart says what it shows; Kotlin works out when.
class BookByNotice {
  BookByNotice({
    required this.tripId,
    required this.train,
    required this.date,
    required this.minute,
    required this.title,
    required this.kicker,
    required this.headline,
    required this.route,
    required this.cells,
    required this.opens,
    required this.ask,
    this.about,
    required this.version,
  });

  String tripId;

  /// A train, or a bus.
  bool train;

  /// The Book by day, yyyy-mm-dd, and the time, in minutes after midnight.
  String date;
  int minute;

  /// What TalkBack and a watch read: "Book your train to MDU today".
  String title;

  /// "PLANNED TRAIN · NO TICKET YET" or "TATKAL NON-AC · OPENS NOW".
  String kicker;

  /// "Book today" or "Book now", in large type.
  String headline;

  /// "MS → MDU".
  String route;

  /// The travel day, the booking and when it opens.
  List<JourneyCell> cells;

  /// For its alarm (mockup 43c): when booking opens, in minutes after
  /// midnight, "Book your Tatkal ticket", and "Chennai to Madurai, Non-AC"
  /// when there is anything to say.
  int opens;
  String ask;
  String? about;

  /// Changes whenever anything above changes.
  String version;
}

/// A card's due-day notification (Phase 6, part 5, mockup A8): one
/// notification at 11:30 am on the due date, with the bill. Dart says what it
/// shows; Kotlin works out when, as for [BookByNotice].
class BillNotice {
  BillNotice({
    required this.accountId,
    required this.date,
    required this.minute,
    required this.title,
    required this.text,
    required this.version,
  });

  /// The card.
  String accountId;

  /// The due date, yyyy-mm-dd, and the time, in minutes after midnight.
  String date;
  int minute;

  /// "Kiwi bill is due today · ₹11,740".
  String title;

  /// "Your expenses on YES BANK ••4417 from 18 Nov to 17 Dec. …"
  String text;

  /// Changes whenever anything above changes.
  String version;
}

/// A task's reminder (Phase 7, part 3, mockup 10g's preview): the task, Due
/// today at 18:00, with Done and Snooze; a payment's has Paid in place of
/// Done, which opens Loopd at the expense form (Phase 12, part 1). Dart works out when it comes, with
/// the lead and quiet hours; Kotlin shows it then, even while Loopd is
/// closed.
class TaskNotice {
  TaskNotice({
    required this.taskId,
    required this.date,
    required this.minute,
    required this.title,
    required this.text,
    required this.version,
    required this.isPayment,
  });

  String taskId;

  /// When it comes: yyyy-mm-dd, and minutes after midnight.
  String date;
  int minute;

  /// The task: "Call electrician".
  String title;

  /// "Due today at 18:00", then the task's details, if any.
  String text;

  /// Changes whenever anything above changes. Done carries it, so a Done
  /// for a task changed since does nothing.
  String version;

  /// It has Paid, not Done.
  bool isPayment;
}

/// The daily summary of overdue and today's tasks (10g), for one day.
class TaskSummaryNotice {
  TaskSummaryNotice({
    required this.date,
    required this.minute,
    required this.title,
    required this.text,
    required this.version,
  });

  /// The day it is for, yyyy-mm-dd, and its time in minutes after midnight.
  String date;
  int minute;

  /// "3 tasks today · 1 overdue".
  String title;

  /// The tasks, overdue first, one a line.
  String text;
  String version;
}

/// A Vault document's expiry reminder (Phase 8, part 3, mockup V10): one
/// notification at 9:00 am, a month before the expiry date. Kotlin works out
/// the day once, when it first sees the date: a reminder day already past
/// comes the next morning instead, and none comes once the document has
/// expired. It writes "expires in 31 days" when it shows it.
class DocumentNotice {
  DocumentNotice({
    required this.documentId,
    required this.date,
    required this.expires,
    required this.minute,
    required this.name,
    required this.expiresText,
    required this.version,
  });

  String documentId;

  /// The reminder day, a month before [expires], yyyy-mm-dd; it may be past.
  String date;

  /// The expiry date, yyyy-mm-dd.
  String expires;

  /// The time, in minutes after midnight: 9:00 am.
  int minute;

  /// "Bike insurance policy".
  String name;

  /// "2 Jan".
  String expiresText;

  /// Changes whenever anything above changes.
  String version;
}

/// The journey, Book by, card bill, task and document notifications (ADR
/// 0008). Dart says what each shows; Kotlin sets the alarms, draws the
/// notifications and puts them back after a restart, without Dart.
@HostApi()
abstract class JourneyApi {
  /// Every saved ticket, in place of what was sent before. A ticket that is
  /// left out was deleted: its notifications and alarms are removed.
  void sync(List<JourneyNotice> journeys);

  /// Every planned trip's Book by reminder, in place of what was sent
  /// before. One left out was deleted or got its ticket: its notification
  /// and alarm are removed.
  void syncBookBy(List<BookByNotice> trips);

  /// Every card's next due-day notification, in place of what was sent
  /// before. One left out was paid, has nothing to pay, or lost its due
  /// day: its notification and alarm are removed.
  void syncBills(List<BillNotice> bills);

  /// Every open task's reminder and the daily summaries for the next days,
  /// in place of what was sent before. A task left out was done, deleted or
  /// lost its reminder: its notification and alarm are removed. [snoozeMinutes]
  /// is how long Snooze waits; with [quietHours], a snooze that would end
  /// between 22:00 and 07:00 waits until 07:00.
  void syncTasks(List<TaskNotice> tasks, List<TaskSummaryNotice> summaries, int snoozeMinutes, bool quietHours);

  /// Every Vault document's expiry reminder, in place of what was sent
  /// before. One left out was deleted or lost its expiry date: its
  /// notification and alarm are removed.
  void syncDocuments(List<DocumentNotice> documents);

  /// Opens the phone's dialer with [number] filled in, to call a bus
  /// conductor. Nothing is called until the owner presses call.
  void dial(String number);

  /// Whether Android lets Loopd ring at an exact minute. Without it, both
  /// notifications come 10 minutes earlier.
  bool exactAlarms();

  /// Whether Allow alarms (T7) was asked on this phone. It is asked once.
  bool alarmsAsked();
  void markAlarmsAsked();

  /// Opens Android's "Alarms & reminders" page for Loopd.
  void openAlarmSettings();

  /// Whether an alarm may open its screen over the app in use (Android's
  /// "Display over other apps"), and Android's page to change that.
  bool overOtherApps();
  void openOverOtherApps();

  /// Whether Loopd's battery use is Unrestricted (Set up Loopd, 31b).
  bool batteryUnrestricted();

  /// Shows Android's question to let Loopd always run in the background.
  void askBatteryUnrestricted();

  /// What a journey notification opened Loopd for: `trip:<id>` for a tap,
  /// `show:<id>` for Show ticket, `book:<id>` for the Book by reminder's I
  /// booked it, `task:<id>` for a task reminder, `pay:<id>` for its Paid, `tasks:summary` for the
  /// daily summary and `document:<id>` for a document's expiry reminder.
  /// Null when none did, and once it is read.
  String? takeOpened();
}

/// Why a mailbox could not be reached (Phase 6, ADR 0019, screens E9 and
/// E10).
enum MailProblem {
  /// Reached: nothing went wrong.
  none,

  /// Gmail refused the app password: mistyped, or removed in the Google
  /// Account since.
  wrongPassword,

  /// Gmail wants an app password the account can't make: no 2-Step
  /// Verification, Advanced Protection, or a work account's rules.
  notAllowed,

  /// No internet, or Gmail didn't answer in time.
  offline,

  /// No app password is kept on this phone for the address, as after a
  /// restore.
  noPassword,

  /// Anything else, such as an answer Loopd can't read.
  failed,

  /// This build never reads mail: the store build and iOS have no internet.
  unavailable,
}

/// The answer to connecting a mailbox.
class MailConnectResult {
  MailConnectResult({required this.problem, this.uidValidity, this.uidNext});

  MailProblem problem;

  /// All Mail's UIDVALIDITY and UIDNEXT when it was connected: only emails
  /// from UIDNEXT on are read (owner, 8 Dec 2026).
  int? uidValidity;
  int? uidNext;
}

/// One bank alert email as plain text, or one BookMyShow or District booking email.
class MailMessage {
  MailMessage({
    required this.uid,
    required this.sender,
    required this.text,
    required this.receivedAt,
    required this.isShow,
  });

  int uid;

  /// The From header's name, such as "YES BANK Alerts", or its address.
  String sender;

  /// A bank email's text part, or its HTML part turned into text. A booking
  /// email's HTML as it came: the ticket is read from the data inside it.
  String text;

  /// From BookMyShow or District, not a bank (Phase 12, part 3).
  bool isShow;

  /// When Gmail received it, in milliseconds since 1970 (UTC).
  int receivedAt;
}

/// What one check of a mailbox found.
class MailFetchResult {
  MailFetchResult({required this.problem, required this.uidValidity, required this.lastUid, required this.messages});

  MailProblem problem;

  /// Where the next check starts. When All Mail's UIDVALIDITY changed, it is
  /// the newest email now, and nothing older is read.
  int uidValidity;
  int lastUid;

  /// New emails from the banks' alert addresses, BookMyShow and District, oldest
  /// first.
  List<MailMessage> messages;
}

/// Fetching bank alert emails from Gmail over IMAP, read-only (Phase 6, ADR
/// 0019). The personal build only; the store build answers `unavailable`.
/// The app password never comes back to Dart: Kotlin keeps it encrypted
/// with a Keystore key.
@HostApi()
abstract class MailApi {
  /// Signs in to [address] with [appPassword] once to check it. When Gmail
  /// accepts it, the password is kept and All Mail's position is returned.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  MailConnectResult connect(String address, String appPassword);

  /// Reads the bank alert emails that came to [address] after [lastUid].
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  MailFetchResult fetch(String address, int uidValidity, int lastUid);

  /// Whether an app password is kept for [address].
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  bool hasPassword(String address);

  /// Forgets the app password kept for [address].
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  void forget(String address);

  /// Opens App passwords in the Google Account, in the browser.
  void openAppPasswords();

  /// District's public movies page, to find a poster in when an email, from
  /// either app, has no picture (ADR 0023). Null when it could not be read. No movie is named.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  String? moviePage();

  /// Downloads a show's picture from its app's picture server and keeps it
  /// encrypted with the ticket files (ADR 0023). Returns its file id, or null
  /// when it could not. Nothing about the booking is sent.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  String? savePicture(String url);
}

/// One app's use on one day (Phase 9, ADR 0020).
class UsageAppDay {
  UsageAppDay({required this.packageName, required this.millis, required this.opens});

  String packageName;

  /// Time on screen, counted from the app's activities coming to the front
  /// until they leave it, the screen goes off or the phone shuts down.
  int millis;

  /// How many times it was opened: it came to the front after another app,
  /// the home screen or a screen-off.
  int opens;
}

/// One day of screen time, from local midnight.
class UsageDayReport {
  UsageDayReport({required this.dayStart, required this.hourMillis, required this.unlocks, required this.apps});

  /// Local midnight, in milliseconds since 1970 (UTC).
  int dayStart;

  /// Time on screen in each of the day's 24 hours, every counted app together.
  List<int> hourMillis;

  /// How many times the phone was unlocked.
  int unlocks;
  List<UsageAppDay> apps;
}

/// What Android still keeps about the last days, today last.
class UsageReport {
  UsageReport({required this.days, this.firstEventAt});

  /// The oldest usage event Android still has, in milliseconds since 1970
  /// (UTC); null when it has none. Days before it have no figures.
  int? firstEventAt;
  List<UsageDayReport> days;
}

/// An app's name and icon, as the phone's app drawer shows them.
class UsageAppInfo {
  UsageAppInfo({required this.packageName, required this.label, this.icon});

  String packageName;
  String label;

  /// A square PNG; null when the app has no icon Loopd can read.
  Uint8List? icon;
}

/// Screen time from Android's usage events (proposal section 9, ADR 0020).
/// Usage access is not a permission question: it is switched on for Loopd
/// in Android's Usage access list. Only apps in the app drawer count, and
/// the home screen never does.
@HostApi()
abstract class UsageApi {
  /// Whether usage access is on for Loopd.
  bool hasAccess();

  /// Opens Android's Usage access list (Loopd's own row where the phone
  /// allows it).
  void openUsageAccess();

  /// Opens Loopd's page in the phone's Settings, where "Allow restricted
  /// settings" is (W2).
  void openAppInfo();

  /// The last [days] days, today last, read from Android's events up to now.
  /// Empty days when usage access is off.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  UsageReport read(int days);

  /// The names and icons of [packages], with icons [iconPx] pixels square.
  /// An app that is no longer on the phone is left out.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  List<UsageAppInfo> appInfo(List<String> packages, int iconPx);

  /// Starts or stops the daily job that saves the finished days
  /// (`wellbeing.daily`, Phase 9, part 2), about once a day, kept by
  /// WorkManager. Starting it again keeps the one already set.
  void keepDailySave(bool on);
}

/// How finding this place went. [denied]: Loopd may not see the precise
/// location. [off]: the phone's location is off. [notFound]: no fix good
/// enough in time, usual in a basement.
enum PlaceStatus { found, denied, off, notFound }

/// This place. The figures are 0 unless [status] is found.
class PlaceResult {
  PlaceResult({required this.status, required this.latitude, required this.longitude, required this.metres});

  PlaceStatus status;
  double latitude;
  double longitude;

  /// The place is right to within this many metres.
  double metres;
}

/// Where did I park (Phase 13, ADR 0025). The location is read only when the
/// owner taps Parked here, never in the background and never logged.
@HostApi()
abstract class PlaceApi {
  /// Asks for the location permission the first time, then finds this place.
  /// Takes up to 15 seconds.
  @async
  PlaceResult find();

  /// Opens the phone's Location page, to turn it on.
  void openLocationSettings();

  /// Opens the place in the phone's maps app. False when there is none.
  bool openInMaps(double latitude, double longitude);
}
