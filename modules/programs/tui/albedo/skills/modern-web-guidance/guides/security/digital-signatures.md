# Sign and verify data with WebCrypto

Use the Web Cryptography API (`crypto.subtle`) to sign and verify messages, tokens or artifacts in the browser with post-quantum (ML-DSA) or classical (`'ECDSA'`, `'Ed25519'`) asymmetric keys when verifiers must check authenticity without holding a shared secret.

For same-party tokens or signed session cookies, use opaque random session IDs or server-side symmetric `'HMAC'` (`'SHA-256'`) instead. Symmetric MACs are already quantum-resistant and compact, whereas ML-DSA signatures (2.4–4.6 KB raw, about 3.2–6.2 KB Base64url-encoded; 4.4 KB for `'ML-DSA-65'` alone) approach or exceed the 4,096-byte cookie limit of RFC 6265. For establishing shared secrets and encrypting confidential payloads, see the `client-side-encryption` guide.

## 1. Choose an algorithm and generate a key pair

ML-DSA (Module-Lattice-Based Digital Signature Algorithm, NIST FIPS 204) gives lattice-based signatures that resist attacks from both classical and quantum computers.

Use `'ML-DSA-65'` by default for general-purpose signing. Choose `'ML-DSA-44'` for smaller public keys and signatures on bandwidth-constrained channels when 128-bit security is enough, or `'ML-DSA-87'` when a security policy requires NIST Category 5 (CNSA 2.0).

| Algorithm name | Security level and use | Public key (`'raw-public'`) | Signature size |
|---|---|---|---|
| `'ML-DSA-44'` | NIST Category 2 (~128-bit); smallest keys and signatures | 1312 bytes | 2420 bytes |
| `'ML-DSA-65'` | NIST Category 3 (~192-bit); recommended default | 1952 bytes | 3309 bytes |
| `'ML-DSA-87'` | NIST Category 5 (~256-bit); highest security margin | 2592 bytes | 4627 bytes |

- The algorithm name is `'ML-DSA-44'`, `'ML-DSA-65'` or `'ML-DSA-87'`. Pre-standardization names such as `'Dilithium'` or `'CRYSTALS-Dilithium'` throw `NotSupportedError`.
- WebCrypto defines no composite hybrid signature algorithms; check other draft algorithms such as SLH-DSA (FIPS 205) with `SubtleCrypto.supports()`. For general web applications, deploy standalone ML-DSA rather than waiting for composite hybrid signatures, unless a regional regulatory profile (such as BSI or ANSSI) requires dual signing.
- ML-DSA takes no `hash` parameter. `'ECDSA'` requires one on `sign()` and `verify()`, such as `{ name: 'ECDSA', hash: 'SHA-384' }` for `'P-384'`.
- Generate the key pair with usages `['sign', 'verify']`:

```javascript
const signerKeyPair = await crypto.subtle.generateKey(
  'ML-DSA-65',
  false,
  ['sign', 'verify'],
);
```

## 2. Export and import keys

The ML-DSA algorithms reject the legacy `'raw'` format in `importKey()` and `exportKey()` with `NotSupportedError`. Use an explicit format:

- `'raw-public'`: the public key bytes (1312, 1952 or 2592 bytes). Import public keys with usage `['verify']`.
- `'raw-seed'`: the 32-byte private key seed, for all three ML-DSA algorithms. `'raw'` and `'raw-private'` both throw `NotSupportedError` on ML-DSA, so store or transmit private keys as `'raw-seed'`, `'pkcs8'` (54 bytes) or `'jwk'` (`kty: 'AKP'`). Import private keys with usage `['sign']`; passing `['sign', 'verify']` to `importKey()` throws `SyntaxError`.
- `'spki'`, `'pkcs8'` and `'jwk'`: supported for all three ML-DSA algorithms.

Export the verification key with `'raw-public'` to serialize it or share it with verifiers:

```javascript
// Signer: export the public key bytes.
const publicKeyBytes = await crypto.subtle.exportKey(
  'raw-public',
  signerKeyPair.publicKey,
);

// Verifier: import them; the usage must be ['verify'] only.
const verifierPublicKey = await crypto.subtle.importKey(
  'raw-public',
  publicKeyBytes,
  'ML-DSA-65',
  true,
  ['verify'],
);
```

If you hold only the private signing `CryptoKey` (even with `extractable: false`), derive its public `CryptoKey` with `crypto.subtle.getPublicKey()` and `['verify']`:

```javascript
const publicKey = await crypto.subtle.getPublicKey(
  signerKeyPair.privateKey,
  ['verify'],
);
```

## 3. Sign and verify

Sign with the private key through `crypto.subtle.sign()`, and check with the public key through `crypto.subtle.verify()`:

```javascript
const payloadBytes = new TextEncoder().encode(
  '{"artifact":"release-v2.4.0.tar.gz","sha256":"9f86d08..."}',
);

const signatureBuffer = await crypto.subtle.sign(
  'ML-DSA-65',
  signerKeyPair.privateKey,
  payloadBytes,
);

const isValid = await crypto.subtle.verify(
  'ML-DSA-65',
  verifierPublicKey,
  signatureBuffer,
  payloadBytes,
);
```

### Domain separation with `ContextParams`

When one key pair serves several purposes, bind each signature to a domain-separation `context` so a signature made for one purpose cannot be replayed in another part of the application or protocol. Pass a `ContextParams` dictionary (`{ name, context }`) to `sign()` and `verify()` instead of the bare algorithm name; `context` is a `BufferSource` (`Uint8Array` or `ArrayBuffer`):

```javascript
const contextBytes = new TextEncoder().encode('release-manifest-v1');

const signatureBuffer = await crypto.subtle.sign(
  { name: 'ML-DSA-65', context: contextBytes },
  signerKeyPair.privateKey,
  payloadBytes,
);

const isValid = await crypto.subtle.verify(
  { name: 'ML-DSA-65', context: contextBytes },
  verifierPublicKey,
  signatureBuffer,
  payloadBytes,
);
```

- `context` takes 0 to 255 bytes; omitting it equals passing `new Uint8Array(0)`. More than 255 bytes rejects with `OperationError`. Use `context` for short, fixed application or protocol labels. Put variable-length headers and key IDs in the length-prefixed signed header (see "Authenticate envelope metadata and pin keys") instead, because `context` is capped at 255 bytes.
- JOSE and COSE interoperability (RFC 9964): when emitting or verifying standard JWS or COSE ML-DSA signatures, omit `context` (or pass `new Uint8Array(0)`), because RFC 9964 requires an empty FIPS 204 `ctx` and authenticates all metadata in the signed protected header.
- `verify()` returns `true` only if the verifier passes exactly the same `context` bytes used for `sign()`.

### Authenticate envelope metadata and pin keys

Never infer the signature algorithm from the public key's byte length, and never trust a wire `suite` or `alg` header that is not pinned. An attacker who controls either can pick a weaker algorithm or key.

- Send raw header bytes: serialize `{ version, suite, keyId }` as UTF-8 `protectedHeaderBytes` and send those exact bytes with the signature, so peers in other languages do not fail on JSON re-serialization differences.

- Pin verification to the trusted key: parse `protectedHeaderBytes`, look up `header.keyId` in the verifier's trust store, and check that `header.suite` matches the pinned suite and the allowlist:

  ```javascript
  // Allowlisted suites; add policy-specific suites (e.g. ML-DSA-87 for CNSA 2.0) here.
  export const SIGNATURE_SUITES = new Map([['ml-dsa-65', { mlDsa: 'ML-DSA-65', fmt: 'raw-public' }]]);

  export function resolvePinnedKey(trustedKeys, protectedHeaderBytes) {
    let header;
    try { header = JSON.parse(new TextDecoder().decode(protectedHeaderBytes)); } catch { return null; }
    const trusted = header?.version === 1 ? trustedKeys.get(header.keyId) : undefined;
    const cfg = trusted && trusted.suite === header.suite ? SIGNATURE_SUITES.get(trusted.suite) : undefined;
    return cfg ? { header, trusted, cfg } : null;
  }
  ```

- Sign the exact length-prefixed header bytes with the payload: prepend a 4-byte big-endian length prefix to `protectedHeaderBytes` before `payloadBytes`. This avoids the 255-byte FIPS 204 `context` cap and boundary ambiguity:

  ```javascript
  export function encodeSigningInput(protectedHeaderBytes, payloadBytes) {
    const input = new Uint8Array(4 + protectedHeaderBytes.byteLength + payloadBytes.byteLength);
    new DataView(input.buffer).setUint32(0, protectedHeaderBytes.byteLength, false);
    input.set(protectedHeaderBytes, 4);
    input.set(payloadBytes, 4 + protectedHeaderBytes.byteLength);
    return input;
  }
  ```

## Upgrading existing implementations

When migrating an existing asymmetric signing system to ML-DSA:

- Pin algorithms to keys during dual verification: while signers move to ML-DSA, map each trusted `keyId` in the verifier's trust store to its expected algorithm or suite, and never let a caller-supplied `alg` or `suite` header choose the verification algorithm.
- Retire legacy trust anchors promptly: while legacy 256-bit (`'P-256'` or `'Ed25519'`) signing keys stay in a verifier's trust store, an attacker who compromises one can forge valid signatures until it is rotated out and removed.
- Keep signing and encryption keys separate: generate distinct keys for ML-DSA signing and ML-KEM encapsulation; post-quantum signing and encryption keys cannot be converted or reused across purposes.
- Skip two-hop classical migrations: where your deployment supports ML-DSA, move straight from legacy 256-bit curves to it instead of through an intermediate `'P-384'` migration; reserve `'P-384'` for environments that cannot deploy ML-DSA yet.

## Browser support and fallback

Baseline status for Web Cryptography: Widely available. It's been Baseline since 2017-09-19.
Supported by: Chrome 37 (Aug 2014), Edge 12 (Jul 2015), Firefox 34 (Dec 2014), and Safari 11 (Sep 2017).

If your Baseline target may lack `SubtleCrypto.supports()` or ML-DSA, detect support with the static `SubtleCrypto.supports()` method and pick the fallback that matches your interoperability and security requirements:

- Post-quantum signing and verification across browsers today (vetted JS or WASM fallback): ML-DSA keys and signatures throw `NotSupportedError` in runtimes without native support. When cross-browser post-quantum verification is required now, use native WebCrypto as the fast path and, when `SubtleCrypto.supports()` is missing or returns `false`, load a vetted JavaScript or WebAssembly ML-DSA implementation with a dynamic `import()`, code-split so supporting runtimes never download it.
- Interim classical stopgap (`'ECDSA'` with `'P-384'` and `'SHA-384'`): when a zero-dependency classical fallback is acceptable during the transition, fall back to `'ECDSA'` on `'P-384'` with `'SHA-384'`, which is preferable to 256-bit curves such as `'P-256'` or `'Ed25519'` but gives no post-quantum protection. WebCrypto `'ECDSA'` produces 96-byte raw `r || s` (IEEE P1363) signatures and 97-byte uncompressed `'raw'` public keys.
- Domain separation: `'ECDSA'` silently ignores `context` in `EcdsaParams` (WebIDL drops unknown dictionary members). In the fallback, prepend a 1-byte length-prefixed `context` (0 to 255 bytes) to the signing input so domain separation behaves the same in both suites.
- `supports()` is a synchronous static method on the `SubtleCrypto` constructor that returns a boolean; `crypto.subtle.supports` is `undefined`. You can probe `'sign'`, `'verify'`, `'generateKey'`, `'importKey'`, `'exportKey'` or `'getPublicKey'`, or pass a `ContextParams` dictionary, as in `SubtleCrypto.supports('sign', { name: 'ML-DSA-65', context })`.
- Key format: runtimes with modern WebCrypto also accept `'raw-public'` for `'ECDSA'`, but use `'raw'` on classical fallback paths for broader compatibility.

```javascript
// Register the interim classical stopgap (non-PQ) alongside ML-DSA from Section 3:
const ECDSA_P384 = { name: 'ECDSA', namedCurve: 'P-384' };
SIGNATURE_SUITES.set('ecdsa-p384-sha384', { hash: 'SHA-384', fmt: 'raw' });

function frameFallbackInput(signingInput, contextBytes) {
  if (contextBytes.byteLength > 255) {
    throw new DOMException('Context must not exceed 255 bytes', 'OperationError');
  }
  const framed = new Uint8Array(1 + contextBytes.byteLength + signingInput.byteLength);
  framed[0] = contextBytes.byteLength;
  framed.set(contextBytes, 1);
  framed.set(signingInput, 1 + contextBytes.byteLength);
  return framed;
}

export function supportsPostQuantumSignatures() {
  return typeof globalThis.SubtleCrypto?.supports === 'function' && SubtleCrypto.supports('sign', 'ML-DSA-65');
}

export async function generateSigningKeyPair(keyId = 'signer-1') {
  const suite = supportsPostQuantumSignatures() ? 'ml-dsa-65' : 'ecdsa-p384-sha384';
  const { mlDsa, fmt } = SIGNATURE_SUITES.get(suite);
  const keyPair = await crypto.subtle.generateKey(mlDsa ?? ECDSA_P384, false, ['sign', 'verify']);
  const publicKeyBytes = new Uint8Array(await crypto.subtle.exportKey(fmt, keyPair.publicKey));
  return { version: 1, suite, keyId, keyFormat: fmt, keyPair, publicKeyBytes };
}

export async function signPayload(signerRecord, payloadBytes, contextBytes = new Uint8Array(0)) {
  const cfg = SIGNATURE_SUITES.get(signerRecord.suite);
  if (!cfg) throw new DOMException(`Unsupported suite: ${signerRecord.suite}`, 'NotSupportedError');
  const header = { version: signerRecord.version ?? 1, suite: signerRecord.suite, keyId: signerRecord.keyId };
  const protectedHeaderBytes = new TextEncoder().encode(JSON.stringify(header));
  const signingInput = encodeSigningInput(protectedHeaderBytes, payloadBytes);
  const sig = cfg.mlDsa
    ? await crypto.subtle.sign({ name: cfg.mlDsa, context: contextBytes }, signerRecord.keyPair.privateKey, signingInput)
    : await crypto.subtle.sign(
        { name: 'ECDSA', hash: cfg.hash },
        signerRecord.keyPair.privateKey,
        frameFallbackInput(signingInput, contextBytes),
      );
  return { header, protectedHeaderBytes, signatureBytes: new Uint8Array(sig) };
}

export async function verifyPayload(
  trustedKeys, // Map<keyId, { suite, publicKeyBytes | publicKey }>
  envelope,    // { protectedHeaderBytes, signatureBytes }
  payloadBytes,
  contextBytes = new Uint8Array(0),
) {
  const { protectedHeaderBytes, signatureBytes } = envelope ?? {};
  const pinned = protectedHeaderBytes && signatureBytes ? resolvePinnedKey(trustedKeys, protectedHeaderBytes) : null;
  if (!pinned) return false;

  const { trusted, cfg } = pinned;
  const signingInput = encodeSigningInput(protectedHeaderBytes, payloadBytes);
  const publicKey = trusted.publicKey ?? await crypto.subtle.importKey(
    cfg.fmt, trusted.publicKeyBytes, cfg.mlDsa ?? ECDSA_P384, true, ['verify'],
  );
  return cfg.mlDsa
    ? crypto.subtle.verify({ name: cfg.mlDsa, context: contextBytes }, publicKey, signatureBytes, signingInput)
    : crypto.subtle.verify(
        { name: 'ECDSA', hash: cfg.hash },
        publicKey,
        signatureBytes,
        frameFallbackInput(signingInput, contextBytes),
      );
}
```
