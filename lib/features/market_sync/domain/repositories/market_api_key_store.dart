/// Secure local key-value storage contract for user-supplied market API keys.
abstract interface class MarketApiKeyStore {
  /// Reads the saved key for [key], returning `''` when absent.
  Future<String> readKey(String key);

  /// Persists [value] under [key], deleting it when empty after trimming.
  Future<void> writeKey(String key, String value);

  /// Reads all requested [keys] into a trimmed key-to-value map.
  Future<Map<String, String>> readAllKeys(Iterable<String> keys);

  /// Persists every entry in [entries], deleting blank values.
  Future<void> writeAllKeys(Map<String, String> entries);
}
