use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::Mutex;

use mv_shared::AppError;
use rand::RngCore;
use rand::rngs::OsRng;

const SERVICE_NAME: &str = "com.moodvoice.app";
const DB_KEY_ACCOUNT: &str = "sqlcipher_master_key_v1";
const TRUSTED_CIRCLE_KEY_ACCOUNT: &str = "trusted_circle_aes256_key_v1";

/// Holds the two isolated 256-bit local encryption keys required by MoodVoice (NFR8 + NFR13):
/// - `db_key`: SQLCipher database passphrase (hex-encoded 32 random bytes)
/// - `trusted_circle_key`: dedicated AES-256-GCM key encrypting Trusted Circle contacts separately
#[derive(Debug, Clone)]
pub struct VaultKeys {
    pub db_key: String,
    pub trusted_circle_key: [u8; 32],
}

pub trait KeyProvider: Send + Sync {
    fn load_or_create_keys(&self) -> Result<VaultKeys, AppError>;
}

/// Cross-platform OS Keychain / Credential Manager / Secret Service key provider.
/// Falls back to a mode-0600 app-sandbox keyfile when no OS secret daemon is available
/// (e.g., headless Linux CI or mobile sandbox until native Keystore bridge runs).
pub struct OsKeyProvider {
    fallback_dir: PathBuf,
}

impl OsKeyProvider {
    pub fn new(app_data_dir: impl Into<PathBuf>) -> Self {
        Self {
            fallback_dir: app_data_dir.into(),
        }
    }

    fn get_or_create_secret(&self, account: &str) -> Result<[u8; 32], AppError> {
        #[cfg(not(any(target_os = "android", target_os = "ios")))]
        {
            if let Ok(entry) = keyring::Entry::new(SERVICE_NAME, account) {
                match entry.get_password() {
                    Ok(existing_hex) => {
                        if let Ok(bytes) = decode_32_bytes(&existing_hex) {
                            return Ok(bytes);
                        }
                    }
                    Err(keyring::Error::NoEntry) => {
                        let key = generate_32_bytes();
                        if entry.set_password(&hex::encode(key)).is_ok() {
                            return Ok(key);
                        }
                    }
                    Err(err) => {
                        tracing::warn!(
                            account,
                            error = %err,
                            "OS keyring unavailable; falling back to sandbox keyfile"
                        );
                    }
                }
            }
        }

        self.load_or_create_sandbox_file(account)
    }

    fn load_or_create_sandbox_file(&self, account: &str) -> Result<[u8; 32], AppError> {
        std::fs::create_dir_all(&self.fallback_dir)
            .map_err(|e| AppError::Storage(format!("Failed to create keystore dir: {e}")))?;
        let key_path = self.fallback_dir.join(format!(".{account}.key"));

        if key_path.exists() {
            let content = std::fs::read_to_string(&key_path)
                .map_err(|e| AppError::Storage(format!("Failed to read keyfile: {e}")))?;
            return decode_32_bytes(content.trim());
        }

        let key = generate_32_bytes();
        write_restricted_file(&key_path, &hex::encode(key))?;
        Ok(key)
    }
}

impl KeyProvider for OsKeyProvider {
    fn load_or_create_keys(&self) -> Result<VaultKeys, AppError> {
        let db_raw = self.get_or_create_secret(DB_KEY_ACCOUNT)?;
        let tc_raw = self.get_or_create_secret(TRUSTED_CIRCLE_KEY_ACCOUNT)?;
        Ok(VaultKeys {
            db_key: hex::encode(db_raw),
            trusted_circle_key: tc_raw,
        })
    }
}

/// Deterministic in-memory key provider for unit/integration tests.
#[derive(Default)]
pub struct MemoryKeyProvider {
    secrets: Mutex<HashMap<String, [u8; 32]>>,
}

impl KeyProvider for MemoryKeyProvider {
    fn load_or_create_keys(&self) -> Result<VaultKeys, AppError> {
        let mut map = self
            .secrets
            .lock()
            .map_err(|_| AppError::Storage("Keystore lock poisoned".to_string()))?;
        let db_raw = *map
            .entry(DB_KEY_ACCOUNT.to_string())
            .or_insert_with(generate_32_bytes);
        let tc_raw = *map
            .entry(TRUSTED_CIRCLE_KEY_ACCOUNT.to_string())
            .or_insert_with(generate_32_bytes);
        Ok(VaultKeys {
            db_key: hex::encode(db_raw),
            trusted_circle_key: tc_raw,
        })
    }
}

fn generate_32_bytes() -> [u8; 32] {
    let mut bytes = [0u8; 32];
    OsRng.fill_bytes(&mut bytes);
    bytes
}

fn decode_32_bytes(encoded: &str) -> Result<[u8; 32], AppError> {
    let decoded = hex::decode(encoded)
        .map_err(|e| AppError::Storage(format!("Corrupted hex key material: {e}")))?;
    decoded
        .try_into()
        .map_err(|_| AppError::Storage("Expected 32-byte encryption key".to_string()))
}

fn write_restricted_file(path: &Path, contents: &str) -> Result<(), AppError> {
    std::fs::write(path, contents)
        .map_err(|e| AppError::Storage(format!("Failed to write keyfile: {e}")))?;
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        let perms = std::fs::Permissions::from_mode(0o600);
        std::fs::set_permissions(path, perms)
            .map_err(|e| AppError::Storage(format!("Failed to secure keyfile permissions: {e}")))?;
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use tempfile::tempdir;

    #[test]
    fn memory_key_provider_returns_distinct_persistent_keys() {
        let provider = MemoryKeyProvider::default();
        let first = provider.load_or_create_keys().expect("first load");
        let second = provider.load_or_create_keys().expect("second load");

        assert_eq!(first.db_key, second.db_key);
        assert_eq!(first.trusted_circle_key, second.trusted_circle_key);
        assert_ne!(
            first.db_key,
            hex::encode(first.trusted_circle_key),
            "Main DB key and Trusted Circle key must be distinct (NFR13)"
        );
    }

    #[test]
    fn sandbox_fallback_persists_isolated_keys() {
        let dir = tempdir().expect("tempdir");
        let provider = OsKeyProvider::new(dir.path());
        let first = provider.load_or_create_sandbox_file("test_db_k").expect("k1");
        let second = provider.load_or_create_sandbox_file("test_db_k").expect("k2");
        assert_eq!(first, second);
    }
}
