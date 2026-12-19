# Encrypt data client-side with WebCrypto

Use the Web Cryptography API (`crypto.subtle`) for client-side or end-to-end encryption (E2EE): establishing shared secrets over untrusted networks with post-quantum Key Encapsulation Mechanisms (KEMs) or classical key agreement, and encrypting payloads with Authenticated Encryption with Associated Data (AEAD).

TLS 1.3 handles post-quantum key exchange at the transport layer between browsers, CDNs and origin servers, so that is not WebCrypto's job. Existing symmetric encryption (`'AES-GCM'`, `'ChaCha20-Poly1305'`, `'SHA-256'`), including the symmetric cipher layer of password-based encryption, is already quantum-resistant and needs no KEM. For signing and verifying messages or artifacts without encrypting them, see the `digital-signatures` guide.

An end-to-end envelope encryption flow has two phases:

- One-time recipient setup (steps 1–2): the recipient generates a key pair, stores the `CryptoKeyPair` in IndexedDB for later sessions, and exports the public key (`'raw-public'`) with its suite and key ID for senders.
- Per-message encryption (steps 3–4): for each payload the sender imports the recipient's public key, calls `encapsulateKey()` to get a fresh one-time shared key and ciphertext capsule, encrypts the payload with a fresh 12-byte IV and authenticated envelope metadata, and sends `{ protectedHeaderBytes, capsuleBytes, iv, ciphertext }` to the recipient.

## 1. Choose a KEM and generate the recipient key pair

In Diffie-Hellman key agreement (`deriveKey()`) both parties combine their keys. A KEM instead uses the recipient's public key to produce both a random shared secret and a ciphertext capsule in one `encapsulateKey()` call; the recipient recovers the same shared key from the capsule with `decapsulateKey()`.

Use `'MLKEM768-X25519'` by default. It combines post-quantum ML-KEM (NIST FIPS 203) with classical `'X25519'`, so the shared secret stays secure as long as either algorithm holds. Choose standalone `'ML-KEM-768'` when a policy requires pure FIPS 203 output with no hybrid component, or `'ML-KEM-1024'` with 256-bit `'AES-GCM'` and `'SHA-384'` or `'SHA-512'` when a policy mandates CNSA 2.0. CNSA 2.0 requires those larger symmetric and hash parameters as a uniform compliance profile; 128-bit symmetric keys and `'SHA-256'` remain quantum-resistant.

| Algorithm name | Security level and use | Public key (`'raw-public'`) | Private seed (`'raw-seed'`) | Ciphertext size |
|---|---|---|---|---|
| `'MLKEM768-X25519'` | Hybrid post-quantum (`'ML-KEM-768'`) + classical (`'X25519'`); recommended default | 1216 bytes | 32 bytes | 1120 bytes |
| `'ML-KEM-768'` | NIST Category 3 (~192-bit); standalone post-quantum KEM | 1184 bytes | 64 bytes | 1088 bytes |
| `'ML-KEM-1024'` | NIST Category 5 (~256-bit); highest security margin | 1568 bytes | 64 bytes | 1568 bytes |

- The algorithm name is `'MLKEM768-X25519'`, `'ML-KEM-768'` or `'ML-KEM-1024'`. Aliases such as `'X-Wing'` or `'X25519MLKEM768'`, and `'ML-KEM-512'`, throw `NotSupportedError`.
- Generate KEM key pairs with `extractable: false` and usages `['encapsulateKey', 'decapsulateKey']` (or `['encapsulateBits', 'decapsulateBits']`). Non-extractable `CryptoKey` and `CryptoKeyPair` objects can be stored in IndexedDB directly through structured cloning (`objectStore.put(recipientKeyPair, 'recipient-kem-key')`), so the private key bytes are never exported:

```javascript
const recipientKeyPair = await crypto.subtle.generateKey(
  'MLKEM768-X25519',
  false,
  ['encapsulateKey', 'decapsulateKey'],
);
```

## 2. Export and import keys

`'MLKEM768-X25519'`, `'ML-KEM-768'`, `'ML-KEM-1024'` and `'ChaCha20-Poly1305'` reject the legacy `'raw'` format in `importKey()` and `exportKey()` with `NotSupportedError`. Use an explicit format:

- `'raw-public'`: public key bytes (1216, 1184 or 1568 bytes). Import KEM public keys with `['encapsulateKey']` (or `['encapsulateBits']`).
- `'raw-seed'`: private key seed bytes (32 for `'MLKEM768-X25519'`, 64 for `'ML-KEM-768'` and `'ML-KEM-1024'`). Import KEM private keys with `['decapsulateKey']` (or `['decapsulateBits']`); passing `['encapsulateKey', 'decapsulateKey']` to `importKey()` or `getPublicKey()` throws `SyntaxError`. `'raw'` and `'raw-private'` both throw `NotSupportedError` on KEM private keys. `'MLKEM768-X25519'` supports only `'raw-public'`, `'raw-seed'` and `'jwk'`, not `'spki'` or `'pkcs8'`.
- `'raw-secret'`: symmetric secret key bytes (`'ChaCha20-Poly1305'`; also accepted for `'AES-GCM'` and `'HKDF'`).

Export the recipient's public key with `'raw-public'` so the bytes can be serialized (for example as Base64 with `new Uint8Array(recipientPublicKeyBytes).toBase64()`, or hex) and shared with senders:

```javascript
// Recipient: export the public key bytes.
const recipientPublicKeyBytes = await crypto.subtle.exportKey(
  'raw-public',
  recipientKeyPair.publicKey,
);

// Sender: import them; the usage must be ['encapsulateKey'].
const importedPublicKey = await crypto.subtle.importKey(
  'raw-public',
  recipientPublicKeyBytes,
  'MLKEM768-X25519',
  true,
  ['encapsulateKey'],
);
```

If you hold only the private `CryptoKey` (even with `extractable: false`), derive its public `CryptoKey` with `crypto.subtle.getPublicKey()`:

```javascript
const publicKey = await crypto.subtle.getPublicKey(
  recipientKeyPair.privateKey,
  ['encapsulateKey'],
);
```

## 3. Encapsulate and decapsulate a shared key

`encapsulateKey()` and `decapsulateKey()` import the 32-byte (256-bit) KEM shared secret into a `CryptoKey` for the algorithm named in `sharedKeyAlgorithm` (using `'raw-secret'` format). Pass `'ChaCha20-Poly1305'` or `'AES-GCM'` to get an AEAD encryption key directly:

```javascript
// Sender encapsulates a 256-bit AEAD key and produces a ciphertext capsule
const { sharedKey: senderKey, ciphertext: encapsulatedCiphertext } =
  await crypto.subtle.encapsulateKey(
    'MLKEM768-X25519',
    importedPublicKey,
    'ChaCha20-Poly1305', // Or 'AES-GCM'
    false,
    ['encrypt', 'decrypt'],
  );

// Recipient decapsulates the ciphertext capsule to recover the identical AEAD key
const recipientKey = await crypto.subtle.decapsulateKey(
  'MLKEM768-X25519',
  recipientKeyPair.privateKey,
  encapsulatedCiphertext,
  'ChaCha20-Poly1305',
  false,
  ['encrypt', 'decrypt'],
);
```

### Domain separation with `'HKDF'`

To bind the shared key to a protocol context (`info` and `salt`), or to derive several subkeys from one encapsulation, pass `'HKDF'` as `sharedKeyAlgorithm` with usage `['deriveKey']`, then call `crypto.subtle.deriveKey()`:

```javascript
const { sharedKey: hkdfBaseKey, ciphertext } = await crypto.subtle.encapsulateKey(
  'MLKEM768-X25519',
  importedPublicKey,
  'HKDF',
  false,
  ['deriveKey'],
);

const aeadKey = await crypto.subtle.deriveKey(
  {
    name: 'HKDF',
    hash: 'SHA-384', // Matches CNSA 2.0 and the P-384 fallback; existing SHA-256 apps remain post-quantum safe.
    salt: new Uint8Array(0), // An empty salt expands to HashLen zeros (RFC 5869 section 2.2).
    info: new TextEncoder().encode('envelope-v1'),
  },
  hkdfBaseKey,
  { name: 'AES-GCM', length: 256 }, // Or 'ChaCha20-Poly1305'.
  false,
  ['encrypt', 'decrypt'],
);
```

## 4. Encrypt and decrypt with `'ChaCha20-Poly1305'` or `'AES-GCM'`

Encrypt every payload with a fresh, cryptographically random 12-byte (96-bit) IV, and never reuse an `(iv, key)` pair. Choose `'ChaCha20-Poly1305'` for consistent constant-time performance on devices without AES hardware acceleration, or `'AES-GCM'` to interoperate with existing WebCrypto, FIPS 140 or CNSA 2.0 deployments.

- `'ChaCha20-Poly1305'` has a fixed 256-bit (32-byte) key: `generateKey('ChaCha20-Poly1305', extractable, ['encrypt', 'decrypt'])` takes a string or `{ name: 'ChaCha20-Poly1305' }` with no `length` property. The `iv` must be exactly 12 bytes, and the 128-bit Poly1305 authentication tag is appended to the ciphertext.
- `'AES-GCM'`: pass `{ name: 'AES-GCM', length: 256 }` to `generateKey()` or `deriveKey()`, and a 12-byte `iv` to `encrypt()` and `decrypt()`.
- Bind unencrypted metadata to the authentication tag through `additionalData` (AAD): the serialized protected `{ version, suite, keyId }` header, the capsule bytes, and any caller metadata such as a record ID or recipient ID. Tampering with the ciphertext, the capsule or that metadata then makes `decrypt()` reject with `OperationError`.

```javascript
/**
 * Encrypts UTF-8 text with an AEAD CryptoKey ('ChaCha20-Poly1305' or 'AES-GCM').
 * @param {CryptoKey} key
 * @param {string} plaintext
 * @param {Uint8Array} [additionalData]
 */
export async function encryptMessage(key, plaintext, additionalData = new Uint8Array(0)) {
  // Fresh 12-byte (96-bit) IV for every message.
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const encoded = new TextEncoder().encode(plaintext);

  const ciphertextBuffer = await crypto.subtle.encrypt(
    {
      name: key.algorithm.name,
      iv,
      additionalData,
    },
    key,
    encoded,
  );

  return { iv, ciphertext: new Uint8Array(ciphertextBuffer) };
}

/**
 * Decrypts and authenticates an AEAD payload. Throws OperationError if tampered.
 * @param {CryptoKey} key
 * @param {Uint8Array} iv
 * @param {Uint8Array} ciphertext
 * @param {Uint8Array} [additionalData]
 */
export async function decryptMessage(key, iv, ciphertext, additionalData = new Uint8Array(0)) {
  const plaintextBuffer = await crypto.subtle.decrypt(
    {
      name: key.algorithm.name,
      iv,
      additionalData,
    },
    key,
    ciphertext,
  );

  return new TextDecoder().decode(plaintextBuffer);
}
```

### Authenticate envelope headers and pin suites

Never infer the KEM from the public key's byte length, and never trust a wire `suite` field that is not pinned. An attacker who can change either can downgrade the suite.

- Send raw header bytes: serialize `{ version, suite, keyId }` as UTF-8 `protectedHeaderBytes` and send those exact bytes with the envelope, so peers in other languages do not fail on JSON re-serialization differences.

- Check against a pinned allowlist: before decapsulating, parse `protectedHeaderBytes` and verify its `version`, `suite` and `keyId` against an explicit allowlist and the recipient's pinned key record:

  ```javascript
  // Allowlisted suites; add policy-specific suites (e.g. ML-KEM-1024 + AES-GCM for CNSA 2.0) here.
  export const ENVELOPE_SUITES = new Map([
    ['mlkem768-x25519-hkdf-sha384-chacha20poly1305', { kem: 'MLKEM768-X25519', aead: 'ChaCha20-Poly1305', fmt: 'raw-public' }],
  ]);

  export function parseAndVerifyHeader(protectedHeaderBytes, recipientRecord) {
    let header;
    try { header = JSON.parse(new TextDecoder().decode(protectedHeaderBytes)); }
    catch { throw new DOMException('Malformed envelope header', 'OperationError'); }
    if (header?.version !== 1 || header.suite !== recipientRecord.suite || header.keyId !== recipientRecord.keyId) {
      throw new DOMException('Envelope header does not match pinned recipient key', 'OperationError');
    }
    const cfg = ENVELOPE_SUITES.get(recipientRecord.suite);
    if (!cfg) throw new DOMException(`Unsupported suite: ${recipientRecord.suite}`, 'NotSupportedError');
    return { header, cfg };
  }
  ```

- Bind the exact wire bytes into AAD and the HKDF `info`: length-prefix the transmitted `protectedHeaderBytes`, the `capsuleBytes` and any caller metadata, so suite downgrade or metadata tampering fails authentication:

  ```javascript
  export function encodeEnvelopeAad(protectedHeaderBytes, capsuleBytes, extraAad = new Uint8Array(0)) {
    // 4-byte big-endian length prefixes prevent boundary ambiguity across wire fields.
    const aad = new Uint8Array(8 + protectedHeaderBytes.byteLength + capsuleBytes.byteLength + extraAad.byteLength);
    const view = new DataView(aad.buffer);
    view.setUint32(0, protectedHeaderBytes.byteLength, false);
    aad.set(protectedHeaderBytes, 4);
    const capOffset = 4 + protectedHeaderBytes.byteLength;
    view.setUint32(capOffset, capsuleBytes.byteLength, false);
    aad.set(capsuleBytes, capOffset + 4);
    aad.set(extraAad, capOffset + 4 + capsuleBytes.byteLength);
    return aad;
  }
  ```

## Upgrading existing implementations

When migrating an existing client-side encryption system to post-quantum KEMs:

- Roll out decrypt-legacy, encrypt-post-quantum first: keep decrypting existing legacy ciphertexts, pinned to each stored key's ID and suite, while new key generation and new encryptions switch to `'MLKEM768-X25519'` (or `'ML-KEM-768'` or `'ML-KEM-1024'`). Retire legacy decryption only after stored payloads are re-encrypted.
- Re-encryption is not retroactive against "harvest now, decrypt later" (HNDL): it protects stored data from then on, but not legacy ciphertexts already transmitted publicly or recorded. Rotate any secrets those ciphertexts exposed.
- Leave symmetric-only encryption alone: existing symmetric encryption (128- or 256-bit `'AES-GCM'`, `'ChaCha20-Poly1305'`, `'SHA-256'`), including the symmetric cipher layer of password-based encryption, is already quantum-resistant and needs no migration unless a compliance profile such as CNSA 2.0 mandates 256-bit AES and `'SHA-384'` or `'SHA-512'`.
- Keep encryption and signing keys separate: generate distinct keys for ML-KEM encapsulation and ML-DSA signing; post-quantum encryption and signing keys cannot be converted or reused across purposes.
- Skip two-hop classical migrations: when moving off legacy 256-bit curves (`'P-256'` or `'X25519'`), go straight to `'MLKEM768-X25519'` instead of through `'P-384'`; reserve `'P-384'` for environments that cannot deploy post-quantum KEMs yet.

## Browser support and fallback

Baseline status for Web Cryptography: Widely available. It's been Baseline since 2017-09-19.
Supported by: Chrome 37 (Aug 2014), Edge 12 (Jul 2015), Firefox 34 (Dec 2014), and Safari 11 (Sep 2017).

If your Baseline target may lack `SubtleCrypto.supports()`, `encapsulateKey()` or `'ChaCha20-Poly1305'`, detect support with the static `SubtleCrypto.supports()` method and pick the fallback that matches your threat model:

- Post-quantum protection across browsers today (vetted JS or WASM fallback): keys and capsules made with native post-quantum WebCrypto throw `NotSupportedError` in runtimes without native support, and silently falling back to classical encryption drops HNDL protection for long-lived secrets. When cross-browser post-quantum confidentiality is required now, use native WebCrypto as the fast path and, when `SubtleCrypto.supports()` is missing or returns `false`, load a vetted JavaScript or WebAssembly ML-KEM implementation with a dynamic `import()`, code-split so supporting runtimes never download it. Otherwise fail closed rather than silently downgrading.
- Interim classical stopgap (`'ECDH'` `'P-384'` + `'HKDF'` `'SHA-384'` + 256-bit `'AES-GCM'`): when a zero-dependency classical fallback is acceptable during the transition, fall back to ephemeral-static `'ECDH'` on `'P-384'`, which is preferable to 256-bit curves such as `'P-256'` or `'X25519'` but gives no post-quantum protection. The sender generates an ephemeral `'ECDH'` `'P-384'` key pair, exports its 97-byte uncompressed `'raw'` public key as the capsule, derives 384 bits with `deriveBits({ name: 'ECDH', public: peerPublicKey }, privateKey, 384)`, and runs those bits through `'HKDF'` (`'SHA-384'`) to derive a 256-bit `'AES-GCM'` key.
- `supports()` is a synchronous static method on the `SubtleCrypto` constructor that returns a boolean; `crypto.subtle.supports` is `undefined`. Bare algorithm strings work for `'encapsulateKey'`, `'decapsulateKey'`, `'generateKey'`, `'importKey'`, `'exportKey'` and `'getPublicKey'`, but probing `'deriveKey'`, `'encrypt'` or `'decrypt'` needs full operation parameters. For `'HKDF'`, pass `{ name: 'HKDF', hash: 'SHA-384', salt: new Uint8Array(0), info: new Uint8Array(0) }`; omitting `salt` or `info` silently returns `false`. For `'encrypt'` and `'decrypt'`, pass an `iv`, as in `{ name: 'ChaCha20-Poly1305', iv: new Uint8Array(12) }`.
- Key format: runtimes with modern WebCrypto also accept `'raw-public'` for `'ECDH'`, but use `'raw'` on classical fallback paths for broader compatibility.

```javascript
// Register the interim classical stopgap (non-PQ) alongside the PQ suite from Section 4:
const ECDH_P384 = { name: 'ECDH', namedCurve: 'P-384' };
ENVELOPE_SUITES.set('ecdh-p384-hkdf-sha384-aes256gcm', {
  aead: { name: 'AES-GCM', length: 256 },
  fmt: 'raw',
});

export function supportsPostQuantumEnvelope() {
  // Full HkdfParams (hash, salt, info) are required or supports('deriveKey', ...) returns false.
  const hkdf = { name: 'HKDF', hash: 'SHA-384', salt: new Uint8Array(0), info: new Uint8Array(0) };
  return (
    typeof globalThis.SubtleCrypto?.supports === 'function' &&
    SubtleCrypto.supports('encapsulateKey', 'MLKEM768-X25519', 'HKDF') &&
    SubtleCrypto.supports('deriveKey', hkdf, 'ChaCha20-Poly1305')
  );
}

export async function generateRecipientKeys(keyId = 'recipient-1') {
  const suite = supportsPostQuantumEnvelope()
    ? 'mlkem768-x25519-hkdf-sha384-chacha20poly1305'
    : 'ecdh-p384-hkdf-sha384-aes256gcm';
  const { kem, fmt } = ENVELOPE_SUITES.get(suite);
  const keyPair = await crypto.subtle.generateKey(
    kem ?? ECDH_P384,
    false,
    kem ? ['encapsulateKey', 'decapsulateKey'] : ['deriveBits'],
  );
  const publicKeyBytes = new Uint8Array(await crypto.subtle.exportKey(fmt, keyPair.publicKey));
  return { version: 1, suite, keyId, keyFormat: fmt, keyPair, publicKeyBytes };
}

async function deriveAeadKey(hkdfKey, aead, info) {
  return crypto.subtle.deriveKey(
    { name: 'HKDF', hash: 'SHA-384', salt: new Uint8Array(0), info },
    hkdfKey,
    aead,
    false,
    ['encrypt', 'decrypt'],
  );
}

async function deriveEcdhAeadKey(privateKey, peerPublicKey, aead, info) {
  const bits = await crypto.subtle.deriveBits({ name: 'ECDH', public: peerPublicKey }, privateKey, 384);
  const hkdfKey = await crypto.subtle.importKey('raw', bits, 'HKDF', false, ['deriveKey']);
  return deriveAeadKey(hkdfKey, aead, info);
}

export async function encapsulateEnvelopeKey(recipientPublic, extraAad = new Uint8Array(0)) {
  const cfg = ENVELOPE_SUITES.get(recipientPublic.suite);
  if (!cfg) throw new DOMException(`Unsupported suite: ${recipientPublic.suite}`, 'NotSupportedError');
  const header = { version: recipientPublic.version ?? 1, suite: recipientPublic.suite, keyId: recipientPublic.keyId };
  const protectedHeaderBytes = new TextEncoder().encode(JSON.stringify(header));
  const pubKey = recipientPublic.publicKey ?? await crypto.subtle.importKey(
    cfg.fmt, recipientPublic.publicKeyBytes, cfg.kem ?? ECDH_P384, true, cfg.kem ? ['encapsulateKey'] : [],
  );

  if (cfg.kem) {
    // Route native KEM output through HKDF so both paths bind header + capsule + AAD consistently.
    const { sharedKey: hkdfKey, ciphertext } = await crypto.subtle.encapsulateKey(
      cfg.kem, pubKey, 'HKDF', false, ['deriveKey'],
    );
    const capsuleBytes = new Uint8Array(ciphertext);
    const aadBytes = encodeEnvelopeAad(protectedHeaderBytes, capsuleBytes, extraAad);
    return {
      header,
      protectedHeaderBytes,
      aadBytes,
      sharedKey: await deriveAeadKey(hkdfKey, cfg.aead, aadBytes),
      capsuleBytes,
    };
  }
  // Classical fallback: ephemeral ECDH P-384 key pair; send 97-byte raw public key as capsule
  const eph = await crypto.subtle.generateKey(ECDH_P384, false, ['deriveBits']);
  const capsuleBytes = new Uint8Array(await crypto.subtle.exportKey('raw', eph.publicKey));
  const aadBytes = encodeEnvelopeAad(protectedHeaderBytes, capsuleBytes, extraAad);
  return {
    header,
    protectedHeaderBytes,
    aadBytes,
    sharedKey: await deriveEcdhAeadKey(eph.privateKey, pubKey, cfg.aead, aadBytes),
    capsuleBytes,
  };
}

export async function decapsulateEnvelopeKey(
  recipientRecord,
  protectedHeaderBytes,
  capsuleBytes,
  extraAad = new Uint8Array(0),
) {
  const { cfg } = parseAndVerifyHeader(protectedHeaderBytes, recipientRecord);
  const aadBytes = encodeEnvelopeAad(protectedHeaderBytes, capsuleBytes, extraAad);

  if (cfg.kem) {
    const hkdfKey = await crypto.subtle.decapsulateKey(
      cfg.kem, recipientRecord.keyPair.privateKey, capsuleBytes, 'HKDF', false, ['deriveKey'],
    );
    return { sharedKey: await deriveAeadKey(hkdfKey, cfg.aead, aadBytes), aadBytes };
  }
  const ephPub = await crypto.subtle.importKey('raw', capsuleBytes, ECDH_P384, true, []);
  return {
    sharedKey: await deriveEcdhAeadKey(recipientRecord.keyPair.privateKey, ephPub, cfg.aead, aadBytes),
    aadBytes,
  };
}
```
