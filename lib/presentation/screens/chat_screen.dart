// Fichier : medass/lib/presentation/screens/chat_screen.dart
// Version avec la correction finale de la variable 'message' non définie.

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

// --- MODÈLE DE DONNÉES ---
class ChatMessage {
  final String id;
  String text;
  final bool isUser;
  bool isLoading;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    this.isLoading = false,
  });
}

// --- ÉCRAN PRINCIPAL ---
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<ChatMessage> _messages = [
    ChatMessage(
      id: '1',
      text:
          'Bonjour ! Je suis **MedAsS**, votre assistant santé. Comment puis-je vous aider aujourd\'hui ?',
      isUser: false,
    ),
  ];

  void _sendMessage() {
    if (_controller.text.trim().isEmpty) return;

    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: _controller.text.trim(),
      isUser: true,
    );

    setState(() {
      _messages.insert(0, userMessage);
    });

    _controller.clear();
    _scrollToBottom();
    _getBotResponse();
  }

  Future<void> _getBotResponse() async {
    final loadingMessageId = DateTime.now().millisecondsSinceEpoch.toString();
    setState(() {
      _messages.insert(
        0,
        ChatMessage(
          id: loadingMessageId,
          text: '',
          isUser: false,
          isLoading: true,
        ),
      );
    });
    _scrollToBottom();

    const streamedResponse = """
D'après les symptômes décrits, voici quelques conseils de base :

*   **Reposez-vous** : Le corps a besoin d'énergie pour guérir.
*   **Hydratez-vous** : Buvez de l'eau régulièrement.
*   **Surveillez votre température**.

**Avertissement** : Ces conseils ne remplacent pas un avis médical. Si vos symptômes s'aggravent, consultez un professionnel de santé.
""";

    final stream = Stream<String>.periodic(const Duration(milliseconds: 30), (
      count,
    ) {
      int length = (count + 1) * 4;
      if (length > streamedResponse.length) {
        length = streamedResponse.length;
      }
      return streamedResponse.substring(0, length);
    }).take(streamedResponse.length);

    await for (final chunk in stream) {
      setState(() {
        final messageIndex = _messages.indexWhere(
          (m) => m.id == loadingMessageId,
        );
        if (messageIndex != -1) {
          _messages[messageIndex].text = chunk;
          if (_messages[messageIndex].isLoading) {
            _messages[messageIndex].isLoading = false;
          }
        }
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 50), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MedAsS Assistant'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1.0,
      ),
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                reverse: true,
                padding: const EdgeInsets.symmetric(vertical: 10.0),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  return _ChatBubble(message: _messages[index]);
                },
              ),
            ),
            _MessageComposer(controller: _controller, onSend: _sendMessage),
          ],
        ),
      ),
    );
  }
}

// --- WIDGETS PERSONNALISÉS ---

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [
      // Avatar
      CircleAvatar(
        backgroundColor: message.isUser ? Colors.grey : const Color(0xFF19C37D),
        child: Icon(
          message.isUser ? Icons.person_outline : Icons.support_agent,
          color: Colors.white,
        ),
      ),
      const SizedBox(width: 12),
      // Conteneur de la bulle
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color:
                message.isUser ? Theme.of(context).primaryColor : Colors.white,
            borderRadius:
                message.isUser
                    ? const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                    )
                    : const BorderRadius.only(
                      topRight: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                    ),
          ),
          child:
              message.isLoading
                  ? const _TypingIndicator()
                  : MarkdownBody(
                    data: message.text,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                        fontSize: 16,
                        color: message.isUser ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
        ),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        mainAxisAlignment:
            message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: message.isUser ? children.reversed.toList() : children,
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _MessageComposer({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, -1),
            blurRadius: 2,
            color: Colors.black.withOpacity(0.05),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Envoyer un message...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide(color: Theme.of(context).primaryColor),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
          const SizedBox(width: 8.0),
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: onSend,
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();
  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Text(
          "MedAsS réfléchit" +
              (['.', '..', '...'][(_controller.value * 3).floor()]),
          // VVVV --- LA CORRECTION EST ICI --- VVVV
          // Le style est maintenant fixe et n'utilise plus la variable 'message' qui n'existe pas ici.
          style: const TextStyle(
            color: Colors.grey,
            fontStyle: FontStyle.italic,
          ),
          // ^^^^ ----------------------------- ^^^^
        );
      },
    );
  }
}
