import 'package:flutter/material.dart';
import 'package:glucosee/theme/app_theme.dart';
import 'package:glucosee/services/gluconet_service.dart';
import 'package:glucosee/screens/patient/gluconet_post_page.dart';

/// Komunitas GlucoNet: forum umum + grup diskusi, tersimpan di Supabase.
class GlucoNetPage extends StatefulWidget {
  const GlucoNetPage({super.key});

  @override
  State<GlucoNetPage> createState() => _GlucoNetPageState();
}

class _GlucoNetPageState extends State<GlucoNetPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _feedKey = GlobalKey<PostFeedState>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        title: const Text('GlucoNet'),
        backgroundColor: AppColors.primaryBlue,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Forum', icon: Icon(Icons.forum, size: 18)),
            Tab(text: 'Grup', icon: Icon(Icons.groups, size: 18)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          PostFeed(key: _feedKey),
          const _GroupList(),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              backgroundColor: AppColors.primaryBlue,
              onPressed: () async {
                final posted = await showNewPostSheet(context);
                if (posted) _feedKey.currentState?.reload();
              },
              child: const Icon(Icons.edit, color: Colors.white),
            )
          : null,
    );
  }
}

/// Lembar untuk menulis postingan baru. Mengembalikan true kalau terkirim.
Future<bool> showNewPostSheet(BuildContext context, {String? groupId, String? groupName}) async {
  final ctrl = TextEditingController();
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) {
      var sending = false;
      return StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 16, right: 16, top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(groupName == null ? 'Postingan baru' : 'Posting di $groupName',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                maxLines: 5,
                maxLength: 2000,
                decoration: InputDecoration(
                  hintText: 'Bagikan pengalaman, tips, atau pertanyaanmu…',
                  fillColor: AppColors.bgLight,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: sending
                      ? null
                      : () async {
                          final text = ctrl.text.trim();
                          if (text.isEmpty) return;
                          setSheet(() => sending = true);
                          try {
                            await GlucoNetService.createPost(text, groupId: groupId);
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } catch (e) {
                            setSheet(() => sending = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                                  content: Text('Gagal memposting: $e'),
                                  backgroundColor: Colors.red));
                            }
                          }
                        },
                  child: Text(sending ? 'Mengirim…' : 'Posting'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  ctrl.dispose();
  return result == true;
}

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  if (d.inDays < 7) return '${d.inDays} hari lalu';
  return '${t.day}/${t.month}/${t.year}';
}

/// Daftar postingan (semua, atau satu grup saja).
class PostFeed extends StatefulWidget {
  final String? groupId;
  const PostFeed({super.key, this.groupId});

  @override
  State<PostFeed> createState() => PostFeedState();
}

class PostFeedState extends State<PostFeed> {
  List<GlucoNetPost> _posts = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final posts = await GlucoNetService.getPosts(groupId: widget.groupId);
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _toggleLike(GlucoNetPost p) async {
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

  Future<void> _delete(GlucoNetPost p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus postingan?'),
        content: const Text('Postingan beserta komentarnya akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true) return;
    await GlucoNetService.deletePost(p.id);
    reload();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: reload,
      child: _error != null
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                const SizedBox(height: 12),
                const Text(
                  'GlucoNet belum bisa dimuat. Pastikan tabel GlucoNet sudah dibuat di Supabase '
                  '(jalankan supabase/fitur_baru.sql).',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(_error!, textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            )
          : _posts.isEmpty
              ? ListView(
                  children: const [
                    SizedBox(height: 120),
                    Icon(Icons.forum_outlined, size: 60, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('Belum ada postingan. Jadilah yang pertama!',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  itemCount: _posts.length,
                  itemBuilder: (_, i) => PostCard(
                    post: _posts[i],
                    showGroup: widget.groupId == null,
                    onLike: () => _toggleLike(_posts[i]),
                    onDelete: () => _delete(_posts[i]),
                    onOpen: () async {
                      await Navigator.push(context,
                          MaterialPageRoute(builder: (_) => GlucoNetPostPage(post: _posts[i])));
                      reload();
                    },
                  ),
                ),
    );
  }
}

class AuthorAvatar extends StatelessWidget {
  final String name;
  final bool isMedic;
  const AuthorAvatar({super.key, required this.name, required this.isMedic});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: isMedic ? Colors.teal.shade100 : AppColors.primaryBlue.withValues(alpha: 0.2),
      child: isMedic
          ? Icon(Icons.medical_services, size: 18, color: Colors.teal.shade700)
          : Text(name.isEmpty ? '?' : name[0].toUpperCase()),
    );
  }
}

class PostCard extends StatelessWidget {
  final GlucoNetPost post;
  final bool showGroup;
  final VoidCallback onLike;
  final VoidCallback onDelete;
  final VoidCallback? onOpen;

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onDelete,
    this.onOpen,
    this.showGroup = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AuthorAvatar(name: post.authorName, isMedic: post.authorIsMedic),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(post.authorName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            if (post.authorIsMedic) ...[
                              const SizedBox(width: 6),
                              _badge('Nakes', Colors.teal),
                            ],
                          ],
                        ),
                        Text(
                          [
                            timeAgo(post.createdAt),
                            if (showGroup && post.groupName != null) post.groupName!,
                          ].join(' • '),
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  if (post.isMine)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.grey),
                      onPressed: onDelete,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(post.content),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: onLike,
                    icon: Icon(post.likedByMe ? Icons.favorite : Icons.favorite_border,
                        size: 18, color: post.likedByMe ? Colors.red : Colors.grey.shade600),
                    label: Text('${post.likeCount}',
                        style: TextStyle(color: Colors.grey.shade800)),
                  ),
                  TextButton.icon(
                    onPressed: onOpen,
                    icon: Icon(Icons.comment_outlined, size: 18, color: Colors.grey.shade600),
                    label: Text('${post.commentCount}',
                        style: TextStyle(color: Colors.grey.shade800)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, MaterialColor c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(color: c.shade50, borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: TextStyle(fontSize: 10, color: c.shade700)),
      );
}

IconData groupIcon(String key) {
  switch (key) {
    case 'restaurant': return Icons.restaurant;
    case 'fitness': return Icons.fitness_center;
    case 'heart': return Icons.favorite;
    default: return Icons.group;
  }
}

class _GroupList extends StatefulWidget {
  const _GroupList();

  @override
  State<_GroupList> createState() => _GroupListState();
}

class _GroupListState extends State<_GroupList> {
  List<GlucoNetGroup> _groups = [];
  bool _loading = true;
  String? _error;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final g = await GlucoNetService.getGroups();
      if (!mounted) return;
      setState(() {
        _groups = g;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _toggle(GlucoNetGroup g) async {
    setState(() => _busy.add(g.id));
    try {
      if (g.joined) {
        await GlucoNetService.leaveGroup(g.id);
      } else {
        await GlucoNetService.joinGroup(g.id);
      }
      if (!mounted) return;
      setState(() {
        g.memberCount += g.joined ? -1 : 1;
        g.joined = !g.joined;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _busy.remove(g.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Grup belum bisa dimuat.\n$_error',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _groups.length,
        itemBuilder: (_, i) {
          final g = _groups[i];
          final busy = _busy.contains(g.id);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: CircleAvatar(
                backgroundColor: AppColors.primaryBlue,
                child: Icon(groupIcon(g.icon), color: Colors.white),
              ),
              title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${g.memberCount} anggota${g.description != null ? '\n${g.description}' : ''}',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: g.description != null,
              trailing: g.joined
                  ? OutlinedButton(
                      onPressed: busy ? null : () => _toggle(g),
                      child: const Text('Keluar', style: TextStyle(fontSize: 12)),
                    )
                  : ElevatedButton(
                      onPressed: busy ? null : () => _toggle(g),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: const Text('Gabung', style: TextStyle(fontSize: 12)),
                    ),
              onTap: () async {
                await Navigator.push(
                    context, MaterialPageRoute(builder: (_) => _GroupFeedPage(group: g)));
                _load();
              },
            ),
          );
        },
      ),
    );
  }
}

class _GroupFeedPage extends StatefulWidget {
  final GlucoNetGroup group;
  const _GroupFeedPage({required this.group});

  @override
  State<_GroupFeedPage> createState() => _GroupFeedPageState();
}

class _GroupFeedPageState extends State<_GroupFeedPage> {
  final _feedKey = GlobalKey<PostFeedState>();

  Future<void> _join() async {
    await GlucoNetService.joinGroup(widget.group.id);
    setState(() {
      widget.group.joined = true;
      widget.group.memberCount += 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(title: Text(g.name)),
      body: Column(
        children: [
          if (!g.joined)
            MaterialBanner(
              content: const Text('Gabung grup ini untuk ikut posting.'),
              actions: [TextButton(onPressed: _join, child: const Text('Gabung'))],
            ),
          Expanded(child: PostFeed(key: _feedKey, groupId: g.id)),
        ],
      ),
      floatingActionButton: g.joined
          ? FloatingActionButton(
              backgroundColor: AppColors.primaryBlue,
              onPressed: () async {
                final posted = await showNewPostSheet(context, groupId: g.id, groupName: g.name);
                if (posted) _feedKey.currentState?.reload();
              },
              child: const Icon(Icons.edit, color: Colors.white),
            )
          : null,
    );
  }
}
