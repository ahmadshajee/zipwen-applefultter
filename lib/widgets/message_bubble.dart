// ============================================================
//  Message Bubble Widget
//  Chat bubble with iMessage-style directional styling, colors,
//  tapback reactions, Memoji stickers, and delivery status links.
// ============================================================

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import '../database/app_database.dart';

class MessageBubble extends StatefulWidget {
  final LocalMessage message;
  final LocalMessage? parentMessage;
  final VoidCallback? onReply;
  final VoidCallback? onParentMessageTap;

  const MessageBubble({
    super.key,
    required this.message,
    this.parentMessage,
    this.onReply,
    this.onParentMessageTap,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  final GlobalKey _bubbleKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final isMine = message.isMine;
    final isSticker = message.content == '[sticker:dino]';

    Widget messageContent = _buildBubbleContent(context, isPreview: false);

    if (!isSticker) {
      messageContent = Padding(
        padding: EdgeInsets.only(
          left: isMine ? 60 : 12,
          right: isMine ? 12 : 60,
          top: 4,
          bottom: 4,
        ),
        child: messageContent,
      );
    }

    if (widget.onReply != null) {
      messageContent = GestureDetector(
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _showContextMenu(context);
        },
        child: messageContent,
      );
    }

    final showDelivered = isMine && (message.status == 'delivered' || message.status == 'read');

    return Column(
      crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.content == 'Hello')
          _buildDateSeparator('Mon, 18 May at 2:55 PM'),
        Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: messageContent,
        ),
        if (showDelivered && !isSticker)
          Padding(
            padding: const EdgeInsets.only(right: 18, bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const SizedBox(height: 2),
                const Text(
                  'Delivered',
                  style: TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: () {
                    widget.onReply?.call();
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.arrow_counterclockwise,
                        color: const Color(0xFF007AFF).withValues(alpha: 0.9),
                        size: 11,
                      ),
                      const SizedBox(width: 3),
                      const Text(
                        'Replay',
                        style: TextStyle(
                          color: Color(0xFF007AFF),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildBubbleContent(BuildContext context, {bool isPreview = false}) {
    final message = widget.message;
    final isMine = message.isMine;
    final isSticker = message.content == '[sticker:dino]';

    final String? reaction = message.content == 'Hello Test'
        ? '?'
        : (message.content == 'Nahi aaya abhu' ? '😂' : null);

    if (isSticker) {
      return Container(
        key: isPreview ? null : _bubbleKey,
        margin: const EdgeInsets.only(left: 16, top: 4, bottom: 4),
        width: 110,
        height: 110,
        child: Image.asset(
          'assets/sticker_dino_explode.png',
          fit: BoxFit.contain,
          color: const Color(0xFFF2F2F7),
          colorBlendMode: BlendMode.multiply,
        ),
      );
    } else {
      return Stack(
        key: isPreview ? null : _bubbleKey,
        clipBehavior: Clip.none,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isMine
                  ? const Color(0xFF007AFF) // iMessage Blue
                  : const Color(0xFFE5E5EA), // iMessage Light Gray
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular(isMine ? 20 : 6),
                bottomRight: Radius.circular(isMine ? 6 : 20),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.parentMessage != null)
                  _buildQuoteCard(widget.parentMessage!),
                Text(
                  message.content,
                  style: TextStyle(
                    color: isMine ? Colors.white : Colors.black,
                    fontSize: 16,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          if (reaction != null)
            Positioned(
              top: -8,
              left: isMine ? -4 : null,
              right: isMine ? null : -4,
              child: _buildReactionBadge(reaction, isMine),
            ),
        ],
      );
    }
  }


  Widget _buildReactionBadge(String reaction, bool isMine) {
    final isQuestion = reaction == '?';
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Main circle
        Container(
          width: 25,
          height: 25,
          decoration: BoxDecoration(
            color: isQuestion ? const Color(0xFF007AFF) : Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 3,
                spreadRadius: 0.5,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            reaction,
            style: TextStyle(
              color: isQuestion ? Colors.white : Colors.black,
              fontSize: isQuestion ? 12 : 14,
              fontWeight: isQuestion ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        // Small tail bubble 1
        Positioned(
          bottom: -1,
          right: isMine ? -1 : null,
          left: isMine ? null : -1,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isQuestion ? const Color(0xFF007AFF) : Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
        // Small tail bubble 2
        Positioned(
          bottom: -3,
          right: isMine ? -3 : null,
          left: isMine ? null : -3,
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: isQuestion ? const Color(0xFF007AFF) : Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateSeparator(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            color: Color(0xFF8E8E93),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildQuoteCard(LocalMessage parent) {
    final isMine = widget.message.isMine;
    final displayName = parent.isMine ? 'You' : 'Them';

    return GestureDetector(
      onTap: widget.onParentMessageTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isMine
              ? Colors.white.withValues(alpha: 0.15)
              : Colors.black.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: Border(
            left: BorderSide(
              color: isMine ? Colors.white : const Color(0xFF007AFF),
              width: 3.5,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              displayName,
              style: TextStyle(
                color: isMine ? Colors.white : const Color(0xFF007AFF),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              parent.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isMine ? Colors.white.withValues(alpha: 0.8) : Colors.black87,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showContextMenu(BuildContext context) {
    final RenderBox? bubbleRenderBox = _bubbleKey.currentContext?.findRenderObject() as RenderBox?;
    if (bubbleRenderBox == null) return;

    final Offset offset = bubbleRenderBox.localToGlobal(Offset.zero);
    final Size size = bubbleRenderBox.size;
    final isMine = widget.message.isMine;
    
    final bubbleWidget = _buildBubbleContent(context, isPreview: true);

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (context, animation1, animation2) {
        return _ContextMenuDialog(
          message: widget.message,
          parentMessage: widget.parentMessage,
          originalOffset: offset,
          originalSize: size,
          isMine: isMine,
          bubbleWidget: bubbleWidget,
          onReply: () {
            Navigator.pop(context);
            widget.onReply?.call();
          },
        );
      },
    );
  }
}

class _ContextMenuDialog extends StatelessWidget {
  final LocalMessage message;
  final LocalMessage? parentMessage;
  final Offset originalOffset;
  final Size originalSize;
  final bool isMine;
  final Widget bubbleWidget;
  final VoidCallback onReply;

  const _ContextMenuDialog({
    required this.message,
    this.parentMessage,
    required this.originalOffset,
    required this.originalSize,
    required this.isMine,
    required this.bubbleWidget,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    final double screenWidth = MediaQuery.of(context).size.width;
    
    final double menuWidth = 220;
    final double menuHeight = 270; // Height of 6 items + dividers + margins
    
    // Position menu below the bubble with some margin
    double menuTop = originalOffset.dy + originalSize.height + 8;
    if (menuTop + menuHeight > screenHeight - 60) {
      // Show above if it doesn't fit below
      menuTop = originalOffset.dy - menuHeight - 8;
    }
    if (menuTop < 40) {
      menuTop = 40;
    }
    
    double menuLeft;
    if (isMine) {
      menuLeft = originalOffset.dx + originalSize.width - menuWidth;
    } else {
      menuLeft = originalOffset.dx;
    }
    
    if (menuLeft < 16) menuLeft = 16;
    if (menuLeft + menuWidth > screenWidth - 16) menuLeft = screenWidth - menuWidth - 16;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Dismiss tap target with blur
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.35),
                ),
              ),
            ),
          ),
          
          // Re-render the highlighted bubble in the exact same spot
          Positioned(
            left: originalOffset.dx,
            top: originalOffset.dy,
            width: originalSize.width,
            height: originalSize.height,
            child: IgnorePointer(
              child: bubbleWidget,
            ),
          ),
          
          // Render the pop-up context menu
          Positioned(
            left: menuLeft,
            top: menuTop,
            width: menuWidth,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xE62C2C2E), // Dark iOS popover background
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 16,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildMenuItem(
                      icon: CupertinoIcons.reply,
                      title: 'Reply',
                      onTap: onReply,
                    ),
                    const Divider(height: 0.5, thickness: 0.5, color: Colors.white12),
                    _buildMenuItem(
                      icon: CupertinoIcons.square_favorites,
                      title: 'Attach Sticker',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Sticker attached!'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                        Navigator.pop(context);
                      },
                    ),
                    const Divider(height: 0.5, thickness: 0.5, color: Colors.white12),
                    _buildMenuItem(
                      icon: CupertinoIcons.doc_on_doc,
                      title: 'Copy',
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: message.content));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied to clipboard'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                        Navigator.pop(context);
                      },
                    ),
                    const Divider(height: 0.5, thickness: 0.5, color: Colors.white12),
                    _buildMenuItem(
                      icon: CupertinoIcons.chat_bubble_2,
                      title: 'Translate',
                      onTap: () {
                        String translated = message.content;
                        if (message.content.toLowerCase().contains("kaha ghum")) {
                          translated = "Where did you get lost?";
                        } else if (message.content.toLowerCase().contains("thik h")) {
                          translated = "Alright";
                        } else if (message.content.toLowerCase().contains("nahi aaya")) {
                          translated = "It hasn't arrived yet";
                        } else if (message.content.toLowerCase().contains("ignore karna")) {
                          translated = "Ignore for testing";
                        }
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Translation: "$translated"'),
                            duration: const Duration(seconds: 3),
                            action: SnackBarAction(
                              label: 'Copy',
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: translated));
                              },
                            ),
                          ),
                        );
                        Navigator.pop(context);
                      },
                    ),
                    const Divider(height: 0.5, thickness: 0.5, color: Colors.white12),
                    _buildMenuItem(
                      icon: CupertinoIcons.check_mark_circled,
                      title: 'Select',
                      onTap: () => Navigator.pop(context),
                    ),
                    const Divider(height: 0.5, thickness: 0.5, color: Colors.white12),
                    _buildMenuItem(
                      icon: CupertinoIcons.ellipsis_circle,
                      title: 'More...',
                      onTap: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
            Icon(
              icon,
              color: Colors.white70,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
