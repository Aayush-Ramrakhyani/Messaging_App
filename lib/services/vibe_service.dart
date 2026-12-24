// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Central service layer for Vibe social, messaging, moderation, and privacy mutations.
class VibeService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Deterministic pair ID for 1-to-1 conversations.
  static String conversationId(String uidA, String uidB) {
    final sorted = [uidA, uidB]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  // ── Direct Messaging & Read Receipts ────────────────────────────────────

  /// Sends a direct message (text, image, or forwarded post) and updates the
  /// corresponding `conversations/{pairId}` summary + unread counter atomically.
  static Future<void> sendDirectMessage({
    required String myId,
    required String myName,
    required String friendId,
    String text = '',
    String type = 'text',
    String? imageUrl,
    String? replyToId,
    String? replyToText,
    String? replyToSender,
    String? sharedPostId,
    String? sharedPostPic,
    String? sharedPostCaption,
    String? sharedPostAuthor,
  }) async {
    final pairId = conversationId(myId, friendId);
    final batch = _db.batch();

    final msgRef = _db.collection('chats').doc();
    final payload = <String, dynamic>{
      'senderId': myId,
      'receiverId': friendId,
      'participants': [myId, friendId],
      'message': text,
      'type': type,
      'isRead': false,
      'isEdited': false,
      'isDeleted': false,
      'timestamp': FieldValue.serverTimestamp(),
    };
    if (imageUrl != null) payload['imageUrl'] = imageUrl;
    if (replyToId != null) {
      payload['replyToId'] = replyToId;
      payload['replyToText'] = replyToText ?? '';
      payload['replyToSender'] = replyToSender ?? '';
    }
    if (sharedPostId != null) {
      payload['sharedPostId'] = sharedPostId;
      payload['sharedPostPic'] = sharedPostPic ?? '';
      payload['sharedPostCaption'] = sharedPostCaption ?? '';
      payload['sharedPostAuthor'] = sharedPostAuthor ?? '';
    }
    batch.set(msgRef, payload);

    final preview = type == 'image'
        ? '📷 Photo'
        : (type == 'post'
            ? '📌 Shared a post'
            : text);

    batch.set(
      _db.collection('conversations').doc(pairId),
      {
        'participants': [myId, friendId],
        'lastMessage': preview,
        'lastSenderId': myId,
        'lastMessageType': type,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCounts.$friendId': FieldValue.increment(1),
      },
      SetOptions(merge: true),
    );

    batch.set(_db.collection('notifications').doc(), {
      'receiverId': friendId,
      'message': preview,
      'senderName': myName,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Marks incoming direct messages as read (when privacy permits) and resets
  /// the caller's unread counter on `conversations/{pairId}`.
  static Future<void> markDirectMessagesRead({
    required String myId,
    required String friendId,
    required List<QueryDocumentSnapshot> unreadDocs,
    bool sendReadReceipts = true,
  }) async {
    final pairId = conversationId(myId, friendId);
    final batch = _db.batch();

    batch.set(
      _db.collection('conversations').doc(pairId),
      {'unreadCounts.$myId': 0},
      SetOptions(merge: true),
    );

    if (sendReadReceipts) {
      for (final doc in unreadDocs) {
        batch.update(doc.reference, {'isRead': true});
      }
    }

    await batch.commit();
  }

  /// Backfills `conversations` docs for legacy `chats` created before this index existed.
  static Future<void> syncLegacyConversations(String myId) async {
    final existing = await _db
        .collection('conversations')
        .where('participants', arrayContains: myId)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) return;

    final chats = await _db
        .collection('chats')
        .where('participants', arrayContains: myId)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .get();
    if (chats.docs.isEmpty) return;

    final latestByFriend = <String, Map<String, dynamic>>{};
    for (final doc in chats.docs) {
      final d = doc.data();
      if (d['timestamp'] == null) continue;
      final friendId = d['senderId'] == myId
          ? (d['receiverId'] as String? ?? '')
          : (d['senderId'] as String? ?? '');
      if (friendId.isEmpty) continue;
      latestByFriend.putIfAbsent(friendId, () => d);
    }

    if (latestByFriend.isEmpty) return;
    final batch = _db.batch();
    for (final entry in latestByFriend.entries) {
      final d = entry.value;
      final pairId = conversationId(myId, entry.key);
      final type = d['type'] as String? ?? 'text';
      final preview = type == 'image'
          ? '📷 Photo'
          : (type == 'post' ? '📌 Shared a post' : (d['message'] as String? ?? ''));
      batch.set(
        _db.collection('conversations').doc(pairId),
        {
          'participants': [myId, entry.key],
          'lastMessage': preview,
          'lastSenderId': d['senderId'] ?? myId,
          'lastMessageType': type,
          'lastMessageTime': d['timestamp'],
          'unreadCounts': {myId: 0, entry.key: 0},
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  /// Edits a sent text message (works for both 1-on-1 `chats` and group subcollections).
  static Future<void> editMessage({
    required DocumentReference docRef,
    required String newText,
    bool isGroup = false,
  }) async {
    final field = isGroup ? 'text' : 'message';
    await docRef.update({
      field: newText,
      'isEdited': true,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Unsends a sent message for everyone while preserving thread alignment.
  static Future<void> unsendMessage({
    required DocumentReference docRef,
    bool isGroup = false,
  }) async {
    final field = isGroup ? 'text' : 'message';
    await docRef.update({
      field: 'This message was unsent',
      'type': 'text',
      'imageUrl': FieldValue.delete(),
      'sharedPostId': FieldValue.delete(),
      'isDeleted': true,
    });
  }

  // ── Group Chat & Admin Controls ─────────────────────────────────────────

  static Future<void> sendGroupMessage({
    required String groupId,
    required String myId,
    required String myName,
    required String myPic,
    List<String> memberIds = const [],
    String text = '',
    String type = 'text',
    String? imageUrl,
    String? replyToId,
    String? replyToText,
    String? replyToSender,
    String? sharedPostId,
    String? sharedPostPic,
    String? sharedPostCaption,
    String? sharedPostAuthor,
  }) async {
    final batch = _db.batch();
    final msgRef = _db
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .doc();

    final payload = <String, dynamic>{
      'senderId': myId,
      'senderName': myName,
      'senderPic': myPic,
      'text': text,
      'type': type,
      'readBy': [myId],
      'isEdited': false,
      'isDeleted': false,
      'timestamp': FieldValue.serverTimestamp(),
    };
    if (imageUrl != null) payload['imageUrl'] = imageUrl;
    if (replyToId != null) {
      payload['replyToId'] = replyToId;
      payload['replyToText'] = replyToText ?? '';
      payload['replyToSender'] = replyToSender ?? '';
    }
    if (sharedPostId != null) {
      payload['sharedPostId'] = sharedPostId;
      payload['sharedPostPic'] = sharedPostPic ?? '';
      payload['sharedPostCaption'] = sharedPostCaption ?? '';
      payload['sharedPostAuthor'] = sharedPostAuthor ?? '';
    }
    batch.set(msgRef, payload);

    final preview = type == 'image'
        ? '📷 Photo'
        : (type == 'post' ? '📌 Shared a post' : text);
    final groupUpdate = <String, dynamic>{
      'lastMessage': preview,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'lastSenderName': myName,
    };
    for (final mId in memberIds) {
      if (mId != myId) {
        groupUpdate['unreadCounts.$mId'] = FieldValue.increment(1);
      }
    }
    batch.update(_db.collection('groups').doc(groupId), groupUpdate);
    await batch.commit();
  }

  static Future<void> markGroupMessagesRead({
    required String groupId,
    required String myId,
    required List<QueryDocumentSnapshot> unreadDocs,
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection('groups').doc(groupId), {
      'unreadCounts.$myId': 0,
    });
    for (final doc in unreadDocs.take(25)) {
      batch.update(doc.reference, {
        'readBy': FieldValue.arrayUnion([myId]),
      });
    }
    await batch.commit();
  }

  static Future<void> pinGroupMessage({
    required String groupId,
    String? messageId,
    String? previewText,
    String? senderName,
  }) async {
    await _db.collection('groups').doc(groupId).update({
      'pinnedMessageId': messageId,
      'pinnedMessageText': previewText,
      'pinnedMessageSender': senderName,
    });
  }

  static Future<void> renameGroup(String groupId, String newName) async {
    await _db.collection('groups').doc(groupId).update({'name': newName});
  }

  static Future<void> toggleMuteGroup(
      String groupId, String myId, bool currentlyMuted) async {
    await _db.collection('groups').doc(groupId).update({
      'mutedBy': currentlyMuted
          ? FieldValue.arrayRemove([myId])
          : FieldValue.arrayUnion([myId]),
    });
  }

  static Future<void> addGroupMembers(
      String groupId, List<String> newMemberIds) async {
    if (newMemberIds.isEmpty) return;
    await _db.collection('groups').doc(groupId).update({
      'members': FieldValue.arrayUnion(newMemberIds),
    });
  }

  static Future<void> removeGroupMember(String groupId, String memberId) async {
    await _db.collection('groups').doc(groupId).update({
      'members': FieldValue.arrayRemove([memberId]),
      'admins': FieldValue.arrayRemove([memberId]),
    });
  }

  static Future<void> toggleGroupAdmin(
      String groupId, String memberId, bool isCurrentlyAdmin) async {
    await _db.collection('groups').doc(groupId).update({
      'admins': isCurrentlyAdmin
          ? FieldValue.arrayRemove([memberId])
          : FieldValue.arrayUnion([memberId]),
    });
  }

  /// Leaves a group cleanly; transfers ownership if the creator leaves and
  /// other members remain, or deletes the group document if it is empty.
  static Future<void> leaveGroup(String groupId, String myId) async {
    final ref = _db.collection('groups').doc(groupId);
    final snap = await ref.get();
    final data = snap.data();
    if (data == null) return;

    final members = List<String>.from((data['members'] as List?) ?? [])
      ..remove(myId);
    if (members.isEmpty) {
      await ref.delete();
      return;
    }

    final admins = List<String>.from((data['admins'] as List?) ?? [])
      ..remove(myId);
    final createdBy = data['createdBy'] as String? ?? '';
    final updates = <String, dynamic>{
      'members': members,
      'admins': admins.isEmpty ? [members.first] : admins,
    };
    if (createdBy == myId) {
      updates['createdBy'] = admins.isNotEmpty ? admins.first : members.first;
    }
    await ref.update(updates);
  }

  // ── Stories (24-Hour Moments) ───────────────────────────────────────────

  static Future<void> createStory({
    required String uid,
    required String username,
    required String profilePic,
    required String type,
    String mediaUrl = '',
    String caption = '',
    int bgIndex = 0,
  }) async {
    final now = DateTime.now();
    await _db.collection('stories').add({
      'uid': uid,
      'username': username,
      'profilepic': profilePic,
      'type': type,
      'mediaUrl': mediaUrl,
      'caption': caption,
      'bgIndex': bgIndex,
      'viewers': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(now.add(const Duration(hours: 24))),
    });
  }

  static Future<void> markStoryViewed(String storyId, String myId) async {
    await _db.collection('stories').doc(storyId).update({
      'viewers': FieldValue.arrayUnion([myId]),
    });
  }

  static Future<void> deleteStory(String storyId) async {
    await _db.collection('stories').doc(storyId).delete();
  }

  // ── Bookmarks, Safety, Privacy & Account Deletion ───────────────────────

  static Future<void> toggleSavePost(
      String myId, String postId, bool isSaved) async {
    await _db.collection('Users').doc(myId).update({
      'savedPosts': isSaved
          ? FieldValue.arrayRemove([postId])
          : FieldValue.arrayUnion([postId]),
    });
  }

  static Future<void> blockUser(String myId, String targetId) async {
    await _db.collection('Users').doc(myId).update({
      'blockedUsers': FieldValue.arrayUnion([targetId]),
    });
  }

  static Future<void> unblockUser(String myId, String targetId) async {
    await _db.collection('Users').doc(myId).update({
      'blockedUsers': FieldValue.arrayRemove([targetId]),
    });
  }

  static Future<void> submitReport({
    required String reportedBy,
    required String targetType,
    required String targetId,
    required String targetOwnerId,
    required String reason,
  }) async {
    await _db.collection('reports').add({
      'reportedBy': reportedBy,
      'targetType': targetType,
      'targetId': targetId,
      'targetOwnerId': targetOwnerId,
      'reason': reason,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updatePrivacySetting(
      String uid, String field, dynamic value) async {
    await _db.collection('Users').doc(uid).update({field: value});
  }

  /// Deletes the user's Firestore profile, friend links, typing indicator, and
  /// Firebase Auth account. Throws [FirebaseAuthException] (`requires-recent-login`)
  /// if reauthentication is needed before calling `user.delete()`.
  static Future<void> deleteAccount(User user) async {
    final uid = user.uid;
    final sent = await _db
        .collection('Friends')
        .where('request_id', isEqualTo: uid)
        .get();
    final recv = await _db
        .collection('Friends')
        .where('receiver_id', isEqualTo: uid)
        .get();

    final batch = _db.batch();
    for (final d in sent.docs) {
      batch.delete(d.reference);
    }
    for (final d in recv.docs) {
      batch.delete(d.reference);
    }
    batch.delete(_db.collection('typing').doc(uid));
    batch.delete(_db.collection('Users').doc(uid));

    await user.delete();
    await batch.commit();
  }
}
