-- 再発行で、どのTokenの代わりに発行したかを残す。応答が端末に届かなかったとき、直前のTokenで再送できるようにする
ALTER TABLE refresh_tokens ADD COLUMN replaced_token_id BIGINT;
CREATE INDEX idx_refresh_tokens_replaced_token_id ON refresh_tokens (replaced_token_id);
