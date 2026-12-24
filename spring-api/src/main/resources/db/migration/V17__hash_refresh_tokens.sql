-- Refresh Token は SHA-256（hex）だけを保存する。発行済みのTokenも変換し、ログイン状態を保つ
UPDATE refresh_tokens SET token = encode(sha256(convert_to(token, 'UTF8')), 'hex');
