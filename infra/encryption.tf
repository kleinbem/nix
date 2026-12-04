# State holds every managed secret, so R2 only gets AES-GCM ciphertext.
# tools/tf-apply.sh injects the passphrase (sops `tofu_state_passphrase`) via
# TF_ENCRYPTION. Losing it means re-importing every resource.
terraform {
  encryption {
    key_provider "pbkdf2" "state_key" {
      # passphrase supplied via TF_ENCRYPTION (sops: tofu_state_passphrase)
    }

    method "aes_gcm" "state_enc" {
      keys = key_provider.pbkdf2.state_key
    }

    state {
      method = method.aes_gcm.state_enc

      # Plaintext state is rejected, read or write. For a one-time
      # `--migrate-state` from plaintext local state, add a temporary
      # `fallback {}` block here, migrate, then remove it.
      enforced = true
    }
  }
}
