import 'package:glucosee/services/auth_service.dart';
import 'package:glucosee/services/supabase_config.dart';

class GlucoNetPost {
  final String id;
  final String authorId;
  final String authorName;
  final bool authorIsMedic;
  final String? groupId;
  final String? groupName;
  final String content;
  final DateTime createdAt;
  int likeCount;
  final int commentCount;
  bool likedByMe;

  GlucoNetPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorIsMedic,
    required this.groupId,
    required this.groupName,
    required this.content,
    required this.createdAt,
    required this.likeCount,
    required this.commentCount,
    required this.likedByMe,
  });

  bool get isMine => authorId == AuthService.currentUser?.id;
}

class GlucoNetComment {
  final String id;
  final String authorId;
  final String authorName;
  final bool authorIsMedic;
  final String content;
  final DateTime createdAt;

  GlucoNetComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorIsMedic,
    required this.content,
    required this.createdAt,
  });

  bool get isMine => authorId == AuthService.currentUser?.id;
}

class GlucoNetGroup {
  final String id;
  final String name;
  final String? description;
  final String icon;
  int memberCount;
  bool joined;

  GlucoNetGroup({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.memberCount,
    required this.joined,
  });
}

class GlucoNetService {
  static final _client = SupabaseConfig.client;
  static String get _me => AuthService.currentUser!.id;

  static const _postSelect = 'id, author_id, group_id, content, created_at, '
      'author:profiles!author_id(name, role), '
      'grp:gluconet_groups(name), '
      'likes:gluconet_likes(count), '
      'comments:gluconet_comments(count)';

  static int _count(dynamic embedded) {
    if (embedded is List && embedded.isNotEmpty) {
      return (embedded.first['count'] as num?)?.toInt() ?? 0;
    }
    return 0;
  }

  // ── POST ──────────────────────────────────────────────

  /// Postingan terbaru. [groupId] null = semua postingan (feed forum).
  static Future<List<GlucoNetPost>> getPosts({String? groupId, int limit = 50}) async {
    var query = _client.from('gluconet_posts').select(_postSelect);
    if (groupId != null) query = query.eq('group_id', groupId);
    final rows = (await query.order('created_at', ascending: false).limit(limit)) as List;
    if (rows.isEmpty) return [];

    final ids = rows.map((r) => r['id'] as String).toList();
    final myLikes = (await _client
            .from('gluconet_likes')
            .select('post_id')
            .eq('user_id', _me)
            .inFilter('post_id', ids)) as List;
    final likedIds = myLikes.map((l) => l['post_id'] as String).toSet();

    return rows.map((r) {
      final author = r['author'] as Map<String, dynamic>?;
      final grp = r['grp'] as Map<String, dynamic>?;
      return GlucoNetPost(
        id: r['id'],
        authorId: r['author_id'],
        authorName: author?['name'] ?? 'Pengguna',
        authorIsMedic: author?['role'] == 'medic',
        groupId: r['group_id'],
        groupName: grp?['name'],
        content: r['content'] ?? '',
        createdAt: DateTime.parse(r['created_at']).toLocal(),
        likeCount: _count(r['likes']),
        commentCount: _count(r['comments']),
        likedByMe: likedIds.contains(r['id']),
      );
    }).toList();
  }

  static Future<void> createPost(String content, {String? groupId}) async {
    await _client.from('gluconet_posts').insert({
      'author_id': _me,
      'group_id': groupId,
      'content': content,
    });
  }

  static Future<void> deletePost(String postId) async {
    await _client.from('gluconet_posts').delete().eq('id', postId);
  }

  static Future<void> setLiked(String postId, bool liked) async {
    if (liked) {
      await _client.from('gluconet_likes').upsert({'post_id': postId, 'user_id': _me});
    } else {
      await _client.from('gluconet_likes').delete().eq('post_id', postId).eq('user_id', _me);
    }
  }

  // ── KOMENTAR ──────────────────────────────────────────

  static Future<List<GlucoNetComment>> getComments(String postId) async {
    final rows = (await _client
        .from('gluconet_comments')
        .select('id, author_id, content, created_at, author:profiles!author_id(name, role)')
        .eq('post_id', postId)
        .order('created_at', ascending: true)) as List;
    return rows.map((r) {
      final author = r['author'] as Map<String, dynamic>?;
      return GlucoNetComment(
        id: r['id'],
        authorId: r['author_id'],
        authorName: author?['name'] ?? 'Pengguna',
        authorIsMedic: author?['role'] == 'medic',
        content: r['content'] ?? '',
        createdAt: DateTime.parse(r['created_at']).toLocal(),
      );
    }).toList();
  }

  static Future<void> addComment(String postId, String content) async {
    await _client.from('gluconet_comments').insert({
      'post_id': postId,
      'author_id': _me,
      'content': content,
    });
  }

  static Future<void> deleteComment(String commentId) async {
    await _client.from('gluconet_comments').delete().eq('id', commentId);
  }

  // ── GRUP ──────────────────────────────────────────────

  static Future<List<GlucoNetGroup>> getGroups() async {
    final rows = (await _client
        .from('gluconet_groups')
        .select('id, name, description, icon, members:gluconet_group_members(count)')
        .order('created_at', ascending: true)) as List;
    final mine = (await _client
        .from('gluconet_group_members')
        .select('group_id')
        .eq('user_id', _me)) as List;
    final joinedIds = mine.map((m) => m['group_id'] as String).toSet();

    return rows
        .map((r) => GlucoNetGroup(
              id: r['id'],
              name: r['name'],
              description: r['description'],
              icon: r['icon'] ?? 'group',
              memberCount: _count(r['members']),
              joined: joinedIds.contains(r['id']),
            ))
        .toList();
  }

  static Future<void> joinGroup(String groupId) async {
    await _client.from('gluconet_group_members').upsert({'group_id': groupId, 'user_id': _me});
  }

  static Future<void> leaveGroup(String groupId) async {
    await _client
        .from('gluconet_group_members')
        .delete()
        .eq('group_id', groupId)
        .eq('user_id', _me);
  }
}
