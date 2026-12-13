ALTER TABLE conversations
ADD COLUMN IF NOT EXISTS classroom_id UUID
REFERENCES classrooms(id) ON DELETE CASCADE;

CREATE INDEX IF NOT EXISTS idx_conversations_classroom
ON conversations(classroom_id);

CREATE INDEX IF NOT EXISTS idx_messages_sender_created
ON messages(sender_id, created_at DESC);
