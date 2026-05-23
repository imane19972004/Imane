import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import '../models/message.dart';
import '../models/journal_entry.dart';

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService(Supabase.instance.client);
});

class SupabaseService {
  final SupabaseClient _client;

  SupabaseService(this._client);

  SupabaseClient get client => _client;
  User? get currentUser => _client.auth.currentUser;
  bool get isAuthenticated => currentUser != null;

  // ─── Auth ──────────────────────────────────────────────────────────────────

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    Gender gender = Gender.unspecified,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'display_name': displayName, 'gender': gender.name},
    );
    return response;
  }

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  // ─── User Profile ──────────────────────────────────────────────────────────

  Future<UserProfile?> getUserProfile() async {
    final userId = currentUser?.id;
    if (userId == null) return null;

    final data = await _client
        .from('user_profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (data == null) return null;
    return UserProfile.fromJson(data);
  }

  Future<void> upsertUserProfile(UserProfile profile) async {
    await _client.from('user_profiles').upsert(profile.toJson());
  }

  Future<void> updateStreak() async {
    final userId = currentUser?.id;
    if (userId == null) return;

    await _client.rpc('update_user_streak', params: {'user_id': userId});
  }

  // ─── Conversations ─────────────────────────────────────────────────────────

  Future<String> createConversation({String? title}) async {
    final userId = currentUser?.id;
    if (userId == null) throw Exception('Not authenticated');

    final data = await _client.from('conversations').insert({
      'user_id': userId,
      'title': title ?? 'Conversation',
      'created_at': DateTime.now().toIso8601String(),
    }).select().single();

    return data['id'] as String;
  }

  Future<List<Map<String, dynamic>>> getConversations() async {
    final userId = currentUser?.id;
    if (userId == null) return [];

    return await _client
        .from('conversations')
        .select('*, messages(count)')
        .eq('user_id', userId)
        .order('updated_at', ascending: false)
        .limit(50);
  }

  Future<void> saveMessage(SakeenaMessage message) async {
    await _client.from('messages').insert(message.toJson());
    // Update conversation timestamp
    await _client.from('conversations').update({
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', message.conversationId);
  }

  Future<List<SakeenaMessage>> getMessages(String conversationId) async {
    final data = await _client
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at');

    return data.map((d) => SakeenaMessage.fromJson(d)).toList();
  }

  // ─── Journal ───────────────────────────────────────────────────────────────

  Future<void> saveJournalEntry(JournalEntry entry) async {
    await _client.from('journal_entries').upsert(entry.toJson());
  }

  Future<List<JournalEntry>> getJournalEntries({int limit = 30}) async {
    final userId = currentUser?.id;
    if (userId == null) return [];

    final data = await _client
        .from('journal_entries')
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false)
        .limit(limit);

    return data.map((d) => JournalEntry.fromJson(d)).toList();
  }

  // ─── Favorites ─────────────────────────────────────────────────────────────

  Future<void> addFavoriteVerse(FavoriteVerse verse) async {
    await _client.from('favorite_verses').insert(verse.toJson());
  }

  Future<void> removeFavoriteVerse(String verseId) async {
    await _client.from('favorite_verses').delete().eq('id', verseId);
  }

  Future<List<FavoriteVerse>> getFavoriteVerses() async {
    final userId = currentUser?.id;
    if (userId == null) return [];

    final data = await _client
        .from('favorite_verses')
        .select()
        .eq('user_id', userId)
        .order('saved_at', ascending: false);

    return data.map((d) => FavoriteVerse.fromJson(d)).toList();
  }

  Future<bool> isVerseFavorited(int surah, int ayah) async {
    final userId = currentUser?.id;
    if (userId == null) return false;

    final data = await _client
        .from('favorite_verses')
        .select('id')
        .eq('user_id', userId)
        .eq('surah_number', surah)
        .eq('verse_number', ayah)
        .maybeSingle();

    return data != null;
  }
}
