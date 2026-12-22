import 'dart:math';

/// Generates high-entropy, human-readable recovery keys for encrypted SQLite
/// backups using a cryptographically secure RNG (`Random.secure()`).
abstract final class BackupKeyGenerator {
  static const String _alphabet = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';

  /// Produces a grouped 24-character recovery key (6 groups of 4), e.g.
  /// `4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4`.
  static String generate({Random? random}) {
    final rng = random ?? Random.secure();
    const groupCount = 6;
    const groupLen = 4;
    final groups = List<String>.generate(groupCount, (_) {
      return List<String>.generate(
        groupLen,
        (_) => _alphabet[rng.nextInt(_alphabet.length)],
      ).join();
    });
    return groups.join('-');
  }

  /// Returns candidate key strings to probe on restore so users can either paste
  /// the exact `XXXX-XXXX-XXXX-XXXX-XXXX-XXXX` key or type a 24-character
  /// recovery key without dashes / in lowercase.
  static List<String> candidateKeys(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return const [];

    final candidates = <String>[trimmed];
    final compact = trimmed.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
    if (RegExp(r'^[2-9A-HJ-NP-Z]{24}$').hasMatch(compact)) {
      final formatted = [
        compact.substring(0, 4),
        compact.substring(4, 8),
        compact.substring(8, 12),
        compact.substring(12, 16),
        compact.substring(16, 20),
        compact.substring(20, 24),
      ].join('-');
      if (!candidates.contains(formatted)) {
        candidates.add(formatted);
      }
    }
    return candidates;
  }
}
