/// Typed errors and versioned AEAD + Argon2id portable encrypted backup codec.
///
/// Uses `package:cryptography` (`Argon2id` + `XChaCha20-Poly1305`) exclusively.
/// No custom cryptographic primitives, no plaintext staging, and no sensitive
/// data in exception messages or logs.
library;

import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Error categories raised by backup, restore, and validation operations.
enum BackupErrorCode {
  invalidPassphrase,
  invalidFormat,
  unsupportedVersion,
  invalidParameters,
  authenticationFailed,
  invalidPayload,
  noStagingPreview,
  stagingCorrupt,
  swapFailed,
  recoveryFailed,
}

/// Typed exception whose [message] never contains sensitive user data, keys,
/// passphrases, or backup contents.
class BackupException implements Exception {
  const BackupException(this.code, this.message);

  final BackupErrorCode code;
  final String message;

  @override
  String toString() => 'BackupException(${code.name}): $message';
}

/// Immutable Argon2id cost parameters stored in the authenticated backup header.
class Argon2idParams {
  const Argon2idParams({
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
  });

  /// OWASP baseline for interactive Argon2id key derivation (`19 MiB`, `t=2`, `p=1`).
  static const Argon2idParams owaspDefault = Argon2idParams(
    memoryKiB: 19456,
    iterations: 2,
    parallelism: 1,
  );

  /// Lower cost parameters reserved strictly for fast automated tests.
  static const Argon2idParams testFast = Argon2idParams(
    memoryKiB: 64,
    iterations: 1,
    parallelism: 1,
  );

  final int memoryKiB;
  final int iterations;
  final int parallelism;

  /// Validates safe parameter bounds to reject malformed or DoS headers.
  void validate() {
    if (parallelism < 1 || parallelism > _maxParallelism) {
      throw const BackupException(
        BackupErrorCode.invalidParameters,
        'Unsupported Argon2id parallelism parameter.',
      );
    }
    if (memoryKiB < 8 * parallelism || memoryKiB > _maxMemoryKiB) {
      throw const BackupException(
        BackupErrorCode.invalidParameters,
        'Unsupported Argon2id memory parameter.',
      );
    }
    if (iterations < 1 || iterations > _maxIterations) {
      throw const BackupException(
        BackupErrorCode.invalidParameters,
        'Unsupported Argon2id iteration parameter.',
      );
    }
  }
}

const List<int> _backupMagic = <int>[
  0x4D, 0x53, 0x42, 0x4B, 0x55, 0x50, 0x30, 0x31, // "MSBKUP01"
];
const int _formatVersionV1 = 1;
const int _cipherIdXChaCha20Poly1305 = 1;
const int _kdfIdArgon2id = 1;
const int _fixedHeaderLength = 28;
const int _defaultSaltLength = 16;
const int _minSaltLength = 16;
const int _maxSaltLength = 64;
const int _xChaChaNonceLength = 24;
const int _poly1305MacLength = 16;
const int _derivedKeyLength = 32;
const int _maxMemoryKiB = 262144; // 256 MiB ceiling against header DoS.
const int _maxIterations = 64;
const int _maxParallelism = 16;

/// Maximum permitted encrypted backup import size (64 MiB).
const int maxBackupImportBytes = 64 * 1024 * 1024;

/// Reads [stream] up to [maxBytes] actual bytes, aborting immediately with
/// [BackupException] when the stream exceeds the ceiling (even when the stream
/// has an unknown length).
Future<Uint8List> readBoundedBytes(
  Stream<List<int>> stream, {
  int maxBytes = maxBackupImportBytes,
}) async {
  final builder = BytesBuilder(copy: false);
  var total = 0;
  await for (final chunk in stream) {
    total += chunk.length;
    if (total > maxBytes) {
      throw const BackupException(
        BackupErrorCode.invalidFormat,
        'Backup file exceeds the 64 MiB size limit.',
      );
    }
    builder.add(chunk);
  }
  return builder.takeBytes();
}

/// Encrypts and decrypts versioned Mindful Spend backup envelopes using
/// `Argon2id` key derivation and `XChaCha20-Poly1305` AEAD.
///
/// Wire format (v1, big-endian integers):
/// - `[0..8)`   ASCII magic `"MSBKUP01"`
/// - `[8]`      format version (`1`)
/// - `[9]`      cipher ID (`1` = XChaCha20-Poly1305)
/// - `[10]`     KDF ID (`1` = Argon2id)
/// - `[11]`     reserved (`0`)
/// - `[12..16)` Argon2id memory in KiB (`uint32 BE`)
/// - `[16..20)` Argon2id iterations (`uint32 BE`)
/// - `[20..24)` Argon2id parallelism (`uint32 BE`)
/// - `[24]`     salt length (`16..64`)
/// - `[25]`     nonce length (`24`)
/// - `[26]`     MAC tag length (`16`)
/// - `[27]`     reserved (`0`)
/// - `[28..28+saltLen)` random salt
/// - `[headerEnd..headerEnd+24)` random XChaCha20 nonce
/// - `[..len-16)` ciphertext
/// - `[len-16..len)` Poly1305 authentication tag
///
/// The entire header `[0..28+saltLen)` is passed as AEAD Associated Data (AAD),
/// so any modification to version, cipher, KDF parameters, lengths, or salt
/// fails authentication.
class BackupCrypto {
  const BackupCrypto({
    this.params = Argon2idParams.owaspDefault,
    this.useIsolate = true,
  });

  final Argon2idParams params;
  final bool useIsolate;

  /// Encrypts a JSON-serializable backup [envelope] with [passphrase].
  ///
  /// Throws [BackupException] for empty passphrase or invalid KDF parameters.
  /// Callers should recommend strong passphrases (e.g., 12+ characters) in UI.
  Future<Uint8List> encryptEnvelope(
    Map<String, Object?> envelope,
    String passphrase,
  ) async {
    _requirePassphrase(passphrase);
    params.validate();

    final plaintext = Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
    try {
      return await encryptBytes(plaintext, passphrase);
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }
  }

  /// Encrypts raw [plaintext] bytes with [passphrase] into the v1 wire format.
  Future<Uint8List> encryptBytes(Uint8List plaintext, String passphrase) async {
    _requirePassphrase(passphrase);
    params.validate();

    final rng = math.Random.secure();
    final salt = Uint8List(_defaultSaltLength);
    for (var i = 0; i < salt.length; i++) {
      salt[i] = rng.nextInt(256);
    }

    final header = _encodeHeader(params, salt);
    final passphraseBytes = Uint8List.fromList(utf8.encode(passphrase));
    final currentParams = params;
    final payloadCopy = Uint8List.fromList(plaintext);

    try {
      final boxBytes = useIsolate
          ? await Isolate.run(
              () => _sealInIsolate(
                header: header,
                salt: salt,
                passphraseBytes: passphraseBytes,
                params: currentParams,
                plaintext: payloadCopy,
              ),
            )
          : await _sealInIsolate(
              header: header,
              salt: salt,
              passphraseBytes: passphraseBytes,
              params: currentParams,
              plaintext: payloadCopy,
            );

      final result = Uint8List(header.length + boxBytes.length);
      result.setRange(0, header.length, header);
      result.setRange(header.length, result.length, boxBytes);
      return result;
    } finally {
      passphraseBytes.fillRange(0, passphraseBytes.length, 0);
      payloadCopy.fillRange(0, payloadCopy.length, 0);
    }
  }

  /// Decrypts and decodes a v1 backup byte array into its JSON envelope.
  ///
  /// Throws [BackupException] on empty passphrase, malformed/truncated header,
  /// unsupported version, invalid KDF parameters, wrong passphrase, tampering,
  /// or invalid JSON structure.
  Future<Map<String, Object?>> decryptEnvelope(
    Uint8List encrypted,
    String passphrase,
  ) async {
    final plaintext = await decryptBytes(encrypted, passphrase);
    try {
      final decoded = jsonDecode(utf8.decode(plaintext));
      if (decoded is! Map<Object?, Object?>) {
        throw const BackupException(
          BackupErrorCode.invalidPayload,
          'Backup payload root must be a JSON object.',
        );
      }
      final map = <String, Object?>{};
      for (final entry in decoded.entries) {
        if (entry.key is! String) {
          throw const BackupException(
            BackupErrorCode.invalidPayload,
            'Backup payload contains a non-string key.',
          );
        }
        map[entry.key! as String] = entry.value;
      }
      return map;
    } on FormatException {
      throw const BackupException(
        BackupErrorCode.invalidPayload,
        'Backup payload is not valid UTF-8 JSON.',
      );
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }
  }

  /// Decrypts and authenticates a v1 backup byte array into raw plaintext bytes.
  Future<Uint8List> decryptBytes(Uint8List encrypted, String passphrase) async {
    _requirePassphrase(passphrase);
    final parsed = _parseHeader(encrypted);
    final boxBytes = Uint8List.fromList(
      encrypted.sublist(parsed.header.length),
    );
    final passphraseBytes = Uint8List.fromList(utf8.encode(passphrase));

    try {
      return useIsolate
          ? await Isolate.run(
              () => _openInIsolate(
                header: parsed.header,
                salt: parsed.salt,
                passphraseBytes: passphraseBytes,
                params: parsed.params,
                boxBytes: boxBytes,
              ),
            )
          : await _openInIsolate(
              header: parsed.header,
              salt: parsed.salt,
              passphraseBytes: passphraseBytes,
              params: parsed.params,
              boxBytes: boxBytes,
            );
    } finally {
      passphraseBytes.fillRange(0, passphraseBytes.length, 0);
    }
  }
}

void _requirePassphrase(String passphrase) {
  if (passphrase.isEmpty) {
    throw const BackupException(
      BackupErrorCode.invalidPassphrase,
      'Backup passphrase must not be empty.',
    );
  }
}

Uint8List _encodeHeader(Argon2idParams params, Uint8List salt) {
  final header = Uint8List(_fixedHeaderLength + salt.length);
  final data = ByteData.sublistView(header);
  for (var i = 0; i < _backupMagic.length; i++) {
    header[i] = _backupMagic[i];
  }
  header[8] = _formatVersionV1;
  header[9] = _cipherIdXChaCha20Poly1305;
  header[10] = _kdfIdArgon2id;
  header[11] = 0;
  data.setUint32(12, params.memoryKiB, Endian.big);
  data.setUint32(16, params.iterations, Endian.big);
  data.setUint32(20, params.parallelism, Endian.big);
  header[24] = salt.length;
  header[25] = _xChaChaNonceLength;
  header[26] = _poly1305MacLength;
  header[27] = 0;
  header.setRange(_fixedHeaderLength, header.length, salt);
  return header;
}

({Uint8List header, Uint8List salt, Argon2idParams params}) _parseHeader(
  Uint8List bytes,
) {
  if (bytes.length < _fixedHeaderLength) {
    throw const BackupException(
      BackupErrorCode.invalidFormat,
      'Backup file is truncated or too short.',
    );
  }
  for (var i = 0; i < _backupMagic.length; i++) {
    if (bytes[i] != _backupMagic[i]) {
      throw const BackupException(
        BackupErrorCode.invalidFormat,
        'Unrecognized backup file header.',
      );
    }
  }

  final version = bytes[8];
  if (version != _formatVersionV1) {
    throw const BackupException(
      BackupErrorCode.unsupportedVersion,
      'Unsupported backup format version.',
    );
  }

  if (bytes[9] != _cipherIdXChaCha20Poly1305 ||
      bytes[10] != _kdfIdArgon2id ||
      bytes[11] != 0 ||
      bytes[27] != 0) {
    throw const BackupException(
      BackupErrorCode.invalidFormat,
      'Unsupported backup cipher or KDF identifier.',
    );
  }

  final data = ByteData.sublistView(bytes);
  final params = Argon2idParams(
    memoryKiB: data.getUint32(12, Endian.big),
    iterations: data.getUint32(16, Endian.big),
    parallelism: data.getUint32(20, Endian.big),
  );
  params.validate();

  final saltLength = bytes[24];
  final nonceLength = bytes[25];
  final macLength = bytes[26];
  if (saltLength < _minSaltLength ||
      saltLength > _maxSaltLength ||
      nonceLength != _xChaChaNonceLength ||
      macLength != _poly1305MacLength) {
    throw const BackupException(
      BackupErrorCode.invalidFormat,
      'Invalid backup header length metadata.',
    );
  }

  final headerLength = _fixedHeaderLength + saltLength;
  final minTotalLength = headerLength + nonceLength + macLength;
  if (bytes.length < minTotalLength) {
    throw const BackupException(
      BackupErrorCode.invalidFormat,
      'Backup file is truncated.',
    );
  }

  final header = Uint8List.fromList(bytes.sublist(0, headerLength));
  final salt = Uint8List.fromList(
    bytes.sublist(_fixedHeaderLength, headerLength),
  );
  return (header: header, salt: salt, params: params);
}

Future<Uint8List> _sealInIsolate({
  required Uint8List header,
  required Uint8List salt,
  required Uint8List passphraseBytes,
  required Argon2idParams params,
  required Uint8List plaintext,
}) async {
  final kdf = Argon2id(
    memory: params.memoryKiB,
    iterations: params.iterations,
    parallelism: params.parallelism,
    hashLength: _derivedKeyLength,
  );
  final cipher = Xchacha20.poly1305Aead();
  final keyBytes = Uint8List.fromList(
    await (await kdf.deriveKey(
      secretKey: SecretKey(passphraseBytes),
      nonce: salt,
    )).extractBytes(),
  );
  final secretKey = SecretKeyData(keyBytes, overwriteWhenDestroyed: true);
  try {
    final nonce = cipher.newNonce();
    final secretBox = await cipher.encrypt(
      plaintext,
      secretKey: secretKey,
      nonce: nonce,
      aad: header,
    );
    return secretBox.concatenation();
  } finally {
    secretKey.destroy();
  }
}

Future<Uint8List> _openInIsolate({
  required Uint8List header,
  required Uint8List salt,
  required Uint8List passphraseBytes,
  required Argon2idParams params,
  required Uint8List boxBytes,
}) async {
  final kdf = Argon2id(
    memory: params.memoryKiB,
    iterations: params.iterations,
    parallelism: params.parallelism,
    hashLength: _derivedKeyLength,
  );
  final cipher = Xchacha20.poly1305Aead();
  final keyBytes = Uint8List.fromList(
    await (await kdf.deriveKey(
      secretKey: SecretKey(passphraseBytes),
      nonce: salt,
    )).extractBytes(),
  );
  final secretKey = SecretKeyData(keyBytes, overwriteWhenDestroyed: true);
  try {
    final secretBox = SecretBox.fromConcatenation(
      boxBytes,
      nonceLength: _xChaChaNonceLength,
      macLength: _poly1305MacLength,
      copy: false,
    );
    final clear = await cipher.decrypt(
      secretBox,
      secretKey: secretKey,
      aad: header,
    );
    return Uint8List.fromList(clear);
  } on SecretBoxAuthenticationError {
    throw const BackupException(
      BackupErrorCode.authenticationFailed,
      'Backup decryption failed: wrong passphrase or corrupted file.',
    );
  } finally {
    secretKey.destroy();
  }
}
