// ============================================================
//  Chat Room Screen
//  Displays messages in a conversation and allows sending.
//  Reads from local decrypted storage only.
// ============================================================

import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../crypto/key_manager.dart';
import '../crypto/session_manager.dart';
import '../services/message_service.dart';
import '../widgets/message_bubble.dart';
import '../widgets/chat_input_bar.dart';

class ChatRoomScreen extends StatefulWidget {
  final String conversationId;
  final String peerName;
  final AppDatabase db;

  static String? activeConversationId;

  const ChatRoomScreen({
    super.key,
    required this.conversationId,
    required this.peerName,
    required this.db,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  late final MessageService _messageService;
  late final ScrollController _scrollController;
  String? _myDeviceId;
  bool _isInitialized = false;
  LocalMessage? _replyingTo;
  LocalConversation? _conversation;
  bool _isSaved = true;
  bool _isSpam = false;

  @override
  void initState() {
    super.initState();
    ChatRoomScreen.activeConversationId = widget.conversationId;
    _scrollController = ScrollController();
    _initServices();
  }

  Future<void> _initServices() async {
    final keyManager = KeyManager(widget.db);
    final sessionManager = SessionManager(widget.db, keyManager);
    _messageService = MessageService(widget.db, keyManager, sessionManager);

    final prefs = await SharedPreferences.getInstance();
    _myDeviceId = prefs.getString('chatizy_device_id');

    final conv = await widget.db.getConversation(widget.conversationId);
    if (conv != null) {
      final savedPeerIds = prefs.getStringList('saved_contact_peer_ids') ?? ['saurabh-user-id'];
      final spamIds = prefs.getStringList('spam_conversation_ids') ?? [];
      _conversation = conv;
      _isSaved = savedPeerIds.contains(conv.peerUserId);
      _isSpam = spamIds.contains(conv.id);
    }

    // Mark conversation as read
    await widget.db.resetUnreadCount(widget.conversationId);

    // Catch up any pending messages for this conversation
    if (_myDeviceId != null) {
      await _messageService.catchUp(_myDeviceId!);
    }

    if (mounted) setState(() => _isInitialized = true);
  }

  @override
  void dispose() {
    if (ChatRoomScreen.activeConversationId == widget.conversationId) {
      ChatRoomScreen.activeConversationId = null;
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _handleSend(String content) async {
    if (_myDeviceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Device not registered. Please restart the app.'),
          backgroundColor: Color(0xFFEA4335),
        ),
      );
      return;
    }

    try {
      final parentId = _replyingTo?.id;
      if (mounted && _replyingTo != null) {
        setState(() {
          _replyingTo = null;
        });
      }
      await _messageService.sendMessage(
        conversationId: widget.conversationId,
        content: content,
        myDeviceId: _myDeviceId!,
        parentMessageId: parentId,
      );
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send: $e'),
            backgroundColor: const Color(0xFFEA4335),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(94),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF2F2F7),
            border: Border(
              bottom: BorderSide(color: Color(0x1A000000), width: 0.5),
            ),
          ),
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 5,
            bottom: 6,
            left: 12,
            right: 12,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Back Button Pill
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(19),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.chevron_left,
                        color: Colors.black,
                        size: 18,
                      ),
                      StreamBuilder<int>(
                        stream: widget.db.watchTotalUnreadCountExcept(widget.conversationId),
                        builder: (context, snapshot) {
                          final count = snapshot.data ?? 0;
                          if (count == 0) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: const BoxDecoration(
                                color: Colors.black,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '$count',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Center Avatar + Info
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF8C9EC5),
                    ),
                    child: widget.peerName == 'Saurabh'
                        ? ClipOval(
                            child: Image.asset(
                              'assets/profile_saurabh.png',
                              fit: BoxFit.cover,
                            ),
                          )
                        : Center(
                            child: Text(
                              _getInitials(widget.peerName),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.peerName,
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        CupertinoIcons.chevron_right,
                        color: Colors.grey,
                        size: 10,
                      ),
                    ],
                  ),
                  if (widget.peerName == 'Saurabh')
                    const Text(
                      'Not on Chatizy yet',
                      style: TextStyle(
                        color: Color(0xFFFF3B30),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),

              // Videocam Button
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  CupertinoIcons.video_camera,
                  color: Colors.black,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
      body: !_isInitialized
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF007AFF)),
            )
          : Column(
              children: [
                // Messages
                Expanded(
                  child: StreamBuilder<List<LocalMessage>>(
                    stream: _messageService.watchMessages(widget.conversationId),
                    builder: (context, snapshot) {
                      final messages = snapshot.data ?? [];

                      if (messages.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 48,
                                color: const Color(0xFF00A884).withValues(alpha: 0.3),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Messages are end-to-end encrypted.\nNo one outside of this chat can read them.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: const Color(0xFF8696A0).withValues(alpha: 0.7),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        _scrollToBottom();
                      });

                      final messageMap = {for (var m in messages) m.id: m};

                      final showUnknownSender = !_isSaved && _conversation != null;
                      final extraCount = (widget.peerName == 'Saurabh' ? 1 : 0) + (showUnknownSender ? 1 : 0);

                      final threadMessages = _replyingTo == null
                          ? <LocalMessage>[]
                          : messages.where((m) => m.id == _replyingTo!.id || m.parentMessageId == _replyingTo!.id).toList();

                      return Stack(
                        children: [
                          ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: messages.length + extraCount,
                            itemBuilder: (context, index) {
                              int msgIndexOffset = 0;
                              
                              if (widget.peerName == 'Saurabh') {
                                if (index == 0) {
                                  return _buildInviteBanner();
                                }
                                msgIndexOffset++;
                              }
                              
                              if (showUnknownSender) {
                                if (index == msgIndexOffset) {
                                  return _buildUnknownSenderBanner(_conversation!);
                                }
                                msgIndexOffset++;
                              }

                              if (index < msgIndexOffset) {
                                return const SizedBox.shrink();
                              }

                              final msg = messages[index - msgIndexOffset];
                              final parentMsg = msg.parentMessageId != null ? messageMap[msg.parentMessageId] : null;
                              return MessageBubble(
                                message: msg,
                                parentMessage: parentMsg,
                                onReply: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _replyingTo = msg;
                                  });
                                },
                                onParentMessageTap: msg.parentMessageId == null ? null : () {
                                  final parentIndex = messages.indexWhere((m) => m.id == msg.parentMessageId);
                                  if (parentIndex != -1) {
                                    final targetIndex = parentIndex + msgIndexOffset;
                                    final offset = targetIndex * 75.0;
                                    _scrollController.animateTo(
                                      offset.clamp(0.0, _scrollController.position.maxScrollExtent),
                                      duration: const Duration(milliseconds: 300),
                                      curve: Curves.easeInOut,
                                    );
                                  }
                                },
                              );
                            },
                          ),
                          
                          if (_replyingTo != null) ...[
                            Positioned.fill(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _replyingTo = null;
                                  });
                                },
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                  child: Container(
                                    color: Colors.black.withValues(alpha: 0.35),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: IgnorePointer(
                                ignoring: false,
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  physics: const ClampingScrollPhysics(),
                                  padding: const EdgeInsets.only(bottom: 8, top: 40),
                                  itemCount: threadMessages.length,
                                  itemBuilder: (context, index) {
                                    final msg = threadMessages[index];
                                    return MessageBubble(
                                      key: ValueKey('thread_${msg.id}'),
                                      message: msg,
                                      parentMessage: null,
                                      onReply: null,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),

                // Reply preview banner
                if (_replyingTo == null) _buildReplyPreview(),

                // Input bar
                ChatInputBar(
                  onSend: _handleSend,
                  placeholder: _replyingTo != null ? 'Reply' : 'iMessage',
                ),
              ],
            ),
    );
  }

  Widget _buildInviteBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x1F000000), width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            CupertinoIcons.info_circle,
            color: Color(0xFFFF3B30),
            size: 20,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Saurabh is not a user yet',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Invite them to Chatizy to start E2E encrypted chats.',
                  style: TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Invitation sent to Saurabh!'),
                  backgroundColor: Color(0xFF007AFF),
                ),
              );
            },
            child: const Text(
              'Invite',
              style: TextStyle(
                color: Color(0xFF007AFF),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  Widget _buildReplyPreview() {
    if (_replyingTo == null) return const SizedBox.shrink();

    final isMine = _replyingTo!.isMine;
    final senderName = isMine ? 'You' : 'Them';

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF2F2F7),
        border: Border(
          top: BorderSide(color: Color(0x1A000000), width: 0.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x1F000000), width: 0.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            // Left accent bar
            Container(
              width: 4,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFF007AFF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            // Text details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Replying to $senderName',
                    style: const TextStyle(
                      color: Color(0xFF007AFF),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _replyingTo!.content,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            // Cancel button
            GestureDetector(
              onTap: () {
                setState(() {
                  _replyingTo = null;
                });
              },
              child: const Icon(
                CupertinoIcons.xmark_circle_fill,
                color: Color(0xFF8E8E93),
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnknownSenderBanner(LocalConversation conv) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x1F000000), width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.person_crop_circle_badge_exclam,
                color: Color(0xFFFF9500),
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${widget.peerName} is not in your contacts',
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  final spamIds = prefs.getStringList('spam_conversation_ids') ?? [];
                  if (!spamIds.contains(widget.conversationId)) {
                    spamIds.add(widget.conversationId);
                    await prefs.setStringList('spam_conversation_ids', spamIds);
                  }
                  setState(() {
                    _isSpam = true;
                  });
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Marked as Spam'),
                        backgroundColor: Color(0xFFFF3B30),
                      ),
                    );
                    Navigator.pop(context);
                  }
                },
                child: const Text(
                  'Mark as Spam',
                  style: TextStyle(
                    color: Color(0xFFFF3B30),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              GestureDetector(
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  final savedPeerIds = prefs.getStringList('saved_contact_peer_ids') ?? ['saurabh-user-id'];
                  if (!savedPeerIds.contains(conv.peerUserId)) {
                    savedPeerIds.add(conv.peerUserId);
                    await prefs.setStringList('saved_contact_peer_ids', savedPeerIds);
                  }
                  setState(() {
                    _isSaved = true;
                  });
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Added to Contacts!'),
                        backgroundColor: Color(0xFF007AFF),
                      ),
                    );
                  }
                },
                child: const Text(
                  'Add to Contacts',
                  style: TextStyle(
                    color: Color(0xFF007AFF),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
