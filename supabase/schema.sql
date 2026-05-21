-- ═══════════════════════════════════════════════════════════════
-- SAKEENA — Supabase Database Schema
-- ═══════════════════════════════════════════════════════════════

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ─── USER PROFILES ──────────────────────────────────────────────────────────
CREATE TABLE user_profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  email TEXT,
  display_name TEXT,
  avatar_url TEXT,
  preferred_language TEXT DEFAULT 'fr' CHECK (preferred_language IN ('fr', 'ar', 'en', 'darija')),
  app_language TEXT DEFAULT 'fr' CHECK (app_language IN ('fr', 'ar', 'en')),
  notifications_enabled BOOLEAN DEFAULT true,
  daily_verse_enabled BOOLEAN DEFAULT true,
  daily_verse_time TEXT DEFAULT '08:00',
  is_premium BOOLEAN DEFAULT false,
  streak INTEGER DEFAULT 0,
  total_conversations INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  last_active_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view own profile" ON user_profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users can update own profile" ON user_profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "Users can insert own profile" ON user_profiles FOR INSERT WITH CHECK (auth.uid() = id);

-- ─── CONVERSATIONS ──────────────────────────────────────────────────────────
CREATE TABLE conversations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES user_profiles(id) ON DELETE CASCADE NOT NULL,
  title TEXT DEFAULT 'Conversation',
  summary TEXT,
  emotion_summary TEXT,
  message_count INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage own conversations" ON conversations
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- ─── MESSAGES ───────────────────────────────────────────────────────────────
CREATE TABLE messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id UUID REFERENCES conversations(id) ON DELETE CASCADE NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
  content TEXT NOT NULL,
  original_language TEXT,
  detected_emotion TEXT,
  verse JSONB,
  is_voice BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage own messages" ON messages
  USING (
    EXISTS (
      SELECT 1 FROM conversations c
      WHERE c.id = conversation_id AND c.user_id = auth.uid()
    )
  );

-- Index for fast retrieval
CREATE INDEX idx_messages_conversation ON messages(conversation_id, created_at);

-- ─── JOURNAL ENTRIES ────────────────────────────────────────────────────────
CREATE TABLE journal_entries (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES user_profiles(id) ON DELETE CASCADE NOT NULL,
  date DATE NOT NULL DEFAULT CURRENT_DATE,
  mood TEXT NOT NULL,
  reflection TEXT,
  gratitude_note TEXT,
  verse_ids TEXT[] DEFAULT '{}',
  prayer_count INTEGER DEFAULT 0,
  mood_score INTEGER DEFAULT 5 CHECK (mood_score BETWEEN 1 AND 10),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, date)
);

ALTER TABLE journal_entries ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage own journal" ON journal_entries
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- ─── FAVORITE VERSES ────────────────────────────────────────────────────────
CREATE TABLE favorite_verses (
  id TEXT PRIMARY KEY, -- surahNumber_verseNumber
  user_id UUID REFERENCES user_profiles(id) ON DELETE CASCADE NOT NULL,
  arabic_text TEXT NOT NULL,
  translation_fr TEXT NOT NULL,
  surah TEXT NOT NULL,
  surah_number INTEGER NOT NULL,
  verse_number INTEGER NOT NULL,
  note TEXT,
  saved_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, surah_number, verse_number)
);

ALTER TABLE favorite_verses ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage own favorites" ON favorite_verses
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- ─── FUNCTIONS ──────────────────────────────────────────────────────────────

-- Auto-create profile on user signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.user_profiles (id, email, display_name, created_at)
  VALUES (
    NEW.id,
    NEW.email,
    NEW.raw_user_meta_data->>'display_name',
    NOW()
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- Update streak
CREATE OR REPLACE FUNCTION update_user_streak(user_id UUID)
RETURNS VOID AS $$
DECLARE
  last_active DATE;
  today DATE := CURRENT_DATE;
BEGIN
  SELECT last_active_at::DATE INTO last_active
  FROM user_profiles
  WHERE id = user_id;

  UPDATE user_profiles
  SET
    streak = CASE
      WHEN last_active = today - INTERVAL '1 day' THEN streak + 1
      WHEN last_active = today THEN streak
      ELSE 1
    END,
    last_active_at = NOW()
  WHERE id = user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Update conversation count
CREATE OR REPLACE FUNCTION increment_conversation_count()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE user_profiles
  SET total_conversations = total_conversations + 1
  WHERE id = NEW.user_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_conversation_created
  AFTER INSERT ON conversations
  FOR EACH ROW EXECUTE PROCEDURE increment_conversation_count();

-- Updated_at trigger
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_user_profiles_updated_at
  BEFORE UPDATE ON user_profiles
  FOR EACH ROW EXECUTE PROCEDURE update_updated_at();

CREATE TRIGGER update_conversations_updated_at
  BEFORE UPDATE ON conversations
  FOR EACH ROW EXECUTE PROCEDURE update_updated_at();
