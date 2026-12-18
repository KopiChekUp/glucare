import 'package:flutter/material.dart';
import 'package:glucosee/theme/app_theme.dart';
import 'package:glucosee/services/gluconet_service.dart';
import 'package:glucosee/screens/patient/gluconet_page.dart';

/// Detail satu postingan GlucoNet beserta komentarnya.
class GlucoNetPostPage extends StatefulWidget {
  final GlucoNetPost post;
  const GlucoNetPostPage({super.key, required this.post});

  @override
  State<GlucoNetPostPage> createState() => _GlucoNetPostPageState();
}

class _GlucoNetPostPageState extends State<GlucoNetPostPage> {
  final _ctrl = TextEditingController();
  List<GlucoNetComment> _comments = [];
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final c = await GlucoNetService.getComments(widget.post.id);
      if (!mounted) return;
      setState(() {
        _comments = c;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await GlucoNetService.addComment(widget.post.id, text);
      _ctrl.clear();
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim komentar: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleLike() async {
    final p = widget.post;
    final liked = !p.likedByMe;
    setState(() {
      p.likedByMe = liked;
      p.likeCount += liked ? 1 : -1;
    });
    try {
      await GlucoNetService.setLiked(p.id, liked);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        p.likedByMe = !liked;
        p.likeCount += liked ? -1 : 1;
      });
    }
  }

  Future<void> _deletePost() async {
    await GlucoNetService.deletePost(widget.post.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _deleteComment(GlucoNetComment c) async {
    await GlucoNetService.deleteComment(c.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(title: const Text('Postingan')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                PostCard(
                  post: widget.post,
                  onLike: _toggleLike,
                  onDelete: _deletePost,
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text('Komentar (${_comments.length})',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                if (_loading)
                  const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ))
                else if (_comments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada komentar.',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                  )
                else
                  ..._comments.map((c) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AuthorAvatar(name: c.authorName, isMedic: c.authorIsMedic),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${c.authorName}${c.authorIsMedic ? ' (Nakes)' : ''}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(timeAgo(c.createdAt),
                                      style: const TextStyle(fontSize: 10, color: Colors.grey)),
                                  const SizedBox(height: 4),
                                  Text(c.content),
                                ],
                              ),
                            ),
                            if (c.isMine)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                                onPressed: () => _deleteComment(c),
                              ),
                          ],
                        ),
                      )),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      maxLength: 1000,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Tulis komentar…',
                        counterText: '',
                        fillColor: AppColors.bgLight,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: _sending
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send, color: AppColors.primaryBlue),
                    onPressed: _sending ? null : _send,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
