use aes_gcm::aead::{Aead, KeyInit};
use aes_gcm::{Aes256Gcm, Nonce};
use argon2::password_hash::SaltString;
use argon2::{Argon2, PasswordHash, PasswordHasher, PasswordVerifier};
use base64::Engine;
use base64::engine::general_purpose::STANDARD as BASE64;
use mv_shared::AppError;
use rand::RngCore;
use rand::rngs::OsRng;

/// Hashes a user PIN with Argon2id (Story 1.2 / NFR).
pub fn hash_pin(pin: &str) -> Result<String, AppError> {
    if pin.len() < 4 || pin.len() > 12 || !pin.chars().all(|c| c.is_ascii_digit()) {
        return Err(AppError::Validation(
            "PIN must contain between 4 and 12 numeric digits".to_string(),
        ));
    }
    let salt = SaltString::generate(&mut OsRng);
    let argon2 = Argon2::default();
    argon2
        .hash_password(pin.as_bytes(), &salt)
        .map(|hash| hash.to_string())
        .map_err(|e| AppError::Auth(format!("Failed to hash PIN: {e}")))
}

/// Verifies a candidate PIN against an Argon2id PHC hash string.
pub fn verify_pin(pin: &str, hash: &str) -> Result<bool, AppError> {
    let parsed = PasswordHash::new(hash)
        .map_err(|e| AppError::Auth(format!("Stored PIN hash is invalid: {e}")))?;
    Ok(Argon2::default()
        .verify_password(pin.as_bytes(), &parsed)
        .is_ok())
}

/// Encrypts Trusted Circle payload with a dedicated 256-bit key (NFR13 isolation).
/// Output format: base64(12-byte random nonce || AES-256-GCM ciphertext).
pub fn encrypt_trusted_circle(plaintext: &[u8], key: &[u8; 32]) -> Result<String, AppError> {
    let cipher = Aes256Gcm::new_from_slice(key)
        .map_err(|e| AppError::Storage(format!("Invalid AES-256 key: {e}")))?;
    let mut nonce_bytes = [0u8; 12];
    OsRng.fill_bytes(&mut nonce_bytes);
    let nonce = Nonce::from_slice(&nonce_bytes);
    let ciphertext = cipher
        .encrypt(nonce, plaintext)
        .map_err(|e| AppError::Storage(format!("Encryption failed: {e}")))?;

    let mut combined = Vec::with_capacity(12 + ciphertext.len());
    combined.extend_from_slice(&nonce_bytes);
    combined.extend_from_slice(&ciphertext);
    Ok(BASE64.encode(combined))
}

/// Decrypts Trusted Circle payload encrypted by [`encrypt_trusted_circle`].
pub fn decrypt_trusted_circle(encoded: &str, key: &[u8; 32]) -> Result<Vec<u8>, AppError> {
    let combined = BASE64
        .decode(encoded)
        .map_err(|e| AppError::Storage(format!("Invalid base64 ciphertext: {e}")))?;
    if combined.len() < 13 {
        return Err(AppError::Storage("Ciphertext too short".to_string()));
    }
    let (nonce_bytes, ciphertext) = combined.split_at(12);
    let cipher = Aes256Gcm::new_from_slice(key)
        .map_err(|e| AppError::Storage(format!("Invalid AES-256 key: {e}")))?;
    cipher
        .decrypt(Nonce::from_slice(nonce_bytes), ciphertext)
        .map_err(|_| AppError::Storage("Decryption failed (wrong key or tampered data)".to_string()))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pin_hash_and_verify_roundtrip() {
        let hash = hash_pin("246810").expect("hash pin");
        assert!(verify_pin("246810", &hash).expect("verify ok"));
        assert!(!verify_pin("000000", &hash).expect("verify wrong"));
    }

    #[test]
    fn trusted_circle_separate_key_encryption() {
        let key_a = [0x42u8; 32];
        let key_b = [0x99u8; 32];
        let payload = br#"[{"name":"Maya","phone":"+33600000000"}]"#;

        let encrypted = encrypt_trusted_circle(payload, &key_a).expect("encrypt");
        let decrypted = decrypt_trusted_circle(&encrypted, &key_a).expect("decrypt");
        assert_eq!(decrypted, payload);

        assert!(decrypt_trusted_circle(&encrypted, &key_b).is_err());
    }
}
