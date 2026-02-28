import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/chat_view_model.dart';
import '../theme/app_colors.dart';
import 'dart:typed_data';

/// Chat screen for collecting child story preferences via Gemini AI.
class ChatScreen extends StatefulWidget {
  final String parentUid;
  final String childId;

  const ChatScreen({super.key, required this.parentUid, required this.childId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatViewModel>().initChat(widget.parentUid, widget.childId);
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final viewModel = context.read<ChatViewModel>();
    final text = _textController.text.trim();
    // Allow sending image-only (empty caption) or text-only messages.
    if (text.isEmpty && viewModel.pendingImageBytes == null) return;
    viewModel.sendMessage(text);
    _textController.clear();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Builds the content of a single chat bubble.
  Widget _buildMessageContent(Uint8List? imageBytes, String text) {
    if (imageBytes == null) return Text(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8.0),
          child: Image.memory(
            imageBytes,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        if (text.isNotEmpty) ...[const SizedBox(height: 6.0), Text(text)],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.skyDayBlue,
              AppColors.skyMorning,
              AppColors.skyDusk,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Consumer<ChatViewModel>(
            builder: (context, viewModel, _) {
              // Scroll to bottom whenever messages change.
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _scrollToBottom(),
              );

              return Column(
                children: [
                  // Custom AppBar with gradient background
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 16.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Story Preferences',
                          style: TextStyle(
                            fontSize: 28.0,
                            fontWeight: FontWeight.w600,
                            color: AppColors.skyNightNavy,
                          ),
                        ),
                        SizedBox(height: 4.0),
                        Text(
                          'Tell me about your child',
                          style: TextStyle(
                            fontSize: 14.0,
                            color: AppColors.skyTwilight,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Saved banner.
                  if (viewModel.preferencesSaved)
                    Container(
                      width: double.infinity,
                      color: AppColors.skySuccess,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 12.0,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: AppColors.skyNightNavy,
                          ),
                          const SizedBox(width: 12.0),
                          const Expanded(
                            child: Text(
                              'Preferences saved!',
                              style: TextStyle(
                                color: AppColors.skyNightNavy,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.0,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text(
                              'Done',
                              style: TextStyle(
                                color: AppColors.skyNightNavy,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Error banner.
                  if (viewModel.errorMessage != null)
                    Container(
                      width: double.infinity,
                      color: AppColors.skyError,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 10.0,
                      ),
                      child: Text(
                        viewModel.errorMessage!,
                        style: const TextStyle(
                          color: AppColors.skyCloud,
                          fontWeight: FontWeight.w500,
                          fontSize: 13.0,
                        ),
                      ),
                    ),

                  // Message list.
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16.0),
                      itemCount: viewModel.messages.length,
                      itemBuilder: (context, index) {
                        final message = viewModel.messages[index];
                        final isUser = message.role == 'user';
                        return Align(
                          alignment: isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 8.0),
                            padding: const EdgeInsets.all(12.0),
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.75,
                            ),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? AppColors.skyLavender
                                  : AppColors.skyCloud,
                              border: isUser
                                  ? null
                                  : Border.all(
                                      color: AppColors.skyTwilight,
                                      width: 0.5,
                                    ),
                              borderRadius: BorderRadius.circular(16.0),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.skyNightNavy.withOpacity(
                                    0.05,
                                  ),
                                  blurRadius: 4.0,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: DefaultTextStyle(
                              style: const TextStyle(
                                color: AppColors.skyNightNavy,
                                fontSize: 14.0,
                              ),
                              child: _buildMessageContent(
                                message.imageBytes,
                                message.text,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  if (viewModel.isLoading)
                    const SizedBox(
                      height: 3.0,
                      child: LinearProgressIndicator(
                        backgroundColor: AppColors.skyLavender,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.skyDayBlue,
                        ),
                      ),
                    ),
                  Divider(
                    height: 1.0,
                    color: AppColors.skyTwilight.withOpacity(0.2),
                  ),

                  // Image preview strip — shown when user has staged an image.
                  if (viewModel.pendingImageBytes != null)
                    _ImagePreview(
                      imageBytes: viewModel.pendingImageBytes!,
                      onRemove: () =>
                          context.read<ChatViewModel>().clearPendingImage(),
                    ),

                  // Input row — disabled once preferences are saved.
                  Container(
                    color: AppColors.skyCloud,
                    padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 12.0),
                    child: Row(
                      children: [
                        // Image picker button.
                        if (!viewModel.preferencesSaved)
                          IconButton(
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                              color: AppColors.skyDayBlue,
                              size: 24.0,
                            ),
                            tooltip: 'Attach image',
                            onPressed: viewModel.isLoading
                                ? null
                                : () =>
                                      context.read<ChatViewModel>().pickImage(),
                          ),
                        Expanded(
                          child: TextField(
                            controller: _textController,
                            enabled: !viewModel.preferencesSaved,
                            onSubmitted: (_) => _sendMessage(),
                            style: const TextStyle(
                              color: AppColors.skyNightNavy,
                              fontSize: 14.0,
                            ),
                            decoration: InputDecoration(
                              hintText: viewModel.preferencesSaved
                                  ? 'Preferences saved!'
                                  : viewModel.pendingImageBytes != null
                                  ? 'Add a caption (optional)…'
                                  : 'Type your message…',
                              hintStyle: const TextStyle(
                                color: AppColors.skyTwilight,
                                fontSize: 13.0,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24.0),
                                borderSide: const BorderSide(
                                  color: AppColors.skyTwilight,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24.0),
                                borderSide: const BorderSide(
                                  color: AppColors.skyDayBlue,
                                  width: 2.0,
                                ),
                              ),
                              filled: true,
                              fillColor: AppColors.skyMorning,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 12.0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        IconButton(
                          icon: const Icon(
                            Icons.send,
                            color: AppColors.skyDayBlue,
                          ),
                          onPressed:
                              viewModel.isLoading || viewModel.preferencesSaved
                              ? null
                              : _sendMessage,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Dismissible image preview strip shown above the chat input.
class _ImagePreview extends StatelessWidget {
  final Uint8List imageBytes;
  final VoidCallback onRemove;

  const _ImagePreview({required this.imageBytes, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.skyMorning,
      padding: const EdgeInsets.fromLTRB(12.0, 8.0, 4.0, 8.0),
      child: Row(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12.0),
                child: Image.memory(
                  imageBytes,
                  height: 80,
                  width: 80,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.skyNightNavy,
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(2.0),
                    child: const Icon(
                      Icons.close,
                      size: 14.0,
                      color: AppColors.skyCloud,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12.0),
          const Expanded(
            child: Text(
              'Image attached — add a caption below (optional)',
              style: TextStyle(
                fontSize: 12.0,
                color: AppColors.skyTwilight,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
