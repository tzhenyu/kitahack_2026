import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/chat_view_model.dart';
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
          child: Image.memory(imageBytes, width: 200, fit: BoxFit.cover),
        ),
        if (text.isNotEmpty) ...
          [
            const SizedBox(height: 6.0),
            Text(text),
          ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Story Preferences'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Consumer<ChatViewModel>(
        builder: (context, viewModel, _) {
          // Scroll to bottom whenever messages change.
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _scrollToBottom(),
          );

          return Column(
            children: [
              // Saved banner.
              if (viewModel.preferencesSaved)
                Container(
                  width: double.infinity,
                  color: Colors.green[100],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 10.0,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 8.0),
                      const Expanded(
                        child: Text(
                          'Preferences saved!',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),

              // Error banner.
              if (viewModel.errorMessage != null)
                Container(
                  width: double.infinity,
                  color: Colors.red[50],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Text(
                    viewModel.errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),

              // Message list.
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12.0),
                  itemCount: viewModel.messages.length,
                  itemBuilder: (context, index) {
                    final message = viewModel.messages[index];
                    final isUser = message.role == 'user';
                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4.0),
                        padding: const EdgeInsets.all(12.0),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: isUser
                              ? Colors.deepPurple[100]
                              : Colors.grey[200],
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: _buildMessageContent(
                          message.imageBytes,
                          message.text,
                        ),
                      ),
                    );
                  },
                ),
              ),

              if (viewModel.isLoading) const LinearProgressIndicator(),
              const Divider(height: 1),

              // Image preview strip — shown when user has staged an image.
              if (viewModel.pendingImageBytes != null)
                _ImagePreview(
                  imageBytes: viewModel.pendingImageBytes!,
                  onRemove: () =>
                      context.read<ChatViewModel>().clearPendingImage(),
                ),

              // Input row — disabled once preferences are saved.
              Padding(
                padding: const EdgeInsets.fromLTRB(8.0, 4.0, 8.0, 8.0),
                child: Row(
                  children: [
                    // Image picker button.
                    if (!viewModel.preferencesSaved)
                      IconButton(
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          color: Colors.deepPurple,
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
                        decoration: InputDecoration(
                          hintText: viewModel.preferencesSaved
                              ? 'Preferences saved!'
                              : viewModel.pendingImageBytes != null
                                  ? 'Add a caption (optional)…'
                                  : 'Type your message…',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.0),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 10.0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    IconButton(
                      icon: const Icon(Icons.send, color: Colors.deepPurple),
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
      color: Colors.grey[100],
      padding: const EdgeInsets.fromLTRB(12.0, 8.0, 4.0, 8.0),
      child: Row(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8.0),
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
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 16.0,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 10.0),
          const Expanded(
            child: Text(
              'Image attached — add a caption below (optional)',
              style: TextStyle(fontSize: 12.0, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}
