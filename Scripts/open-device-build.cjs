// Offline recovery of a private build. Needs only Node's built-in modules.
// Run after extracting the artifact: node open-device-build.cjs <local-key-path>
// The key remains on this computer. No network access, installations or sign-in.
'use strict';
const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');

function readKey(bytes) {
  if (bytes.subarray(0, 11).toString() === '-----BEGIN ') return crypto.createPrivateKey(bytes);
  if (bytes[0] === 123) return crypto.createPrivateKey({format:'jwk', key:JSON.parse(bytes.toString())});
  for (const type of ['pkcs8', 'pkcs1']) {
    try { return crypto.createPrivateKey({format:'der', type, key:bytes}); } catch {}
  }
  throw new Error('Unsupported local key format.');
}

function openBuild(sealed, key, expected) {
  const n = key.asymmetricKeyDetails.modulusLength / 8;
  assert.ok(sealed.length > n + 28);
  const aes = crypto.privateDecrypt({key, oaepHash:'sha256'}, sealed.subarray(0, n));
  const decipher = crypto.createDecipheriv('aes-256-gcm', aes, sealed.subarray(n, n + 12));
  decipher.setAuthTag(sealed.subarray(n + 12, n + 28));
  const plain = Buffer.concat([decipher.update(sealed.subarray(n + 28)), decipher.final()]);
  assert.equal(crypto.createHash('sha256').update(plain).digest('hex'), expected);
  assert.equal(plain.readUInt32LE(0), 0x04034b50);
  return plain;
}

function recover(keyPath) {
  const m = JSON.parse(fs.readFileSync(path.join(__dirname, 'package-inspection.json'), 'utf8'));
  assert.match(m.version, /^\d+\.\d+\.\d+$/);
  assert.match(m.build, /^\d+$/);
  const source = path.join(__dirname, 'Kept-' + m.build + '.bin');
  const target = path.join(__dirname, 'Kept-' + m.version + '-build-' + m.build + '.ipa');
  const ipa = openBuild(fs.readFileSync(source), readKey(fs.readFileSync(keyPath)), m.sha256);
  fs.writeFileSync(target, ipa, { flag:'wx', mode:0o600 });
  console.log('Verified unsigned package:', target);
  console.log('SHA-256:', m.sha256);
}

if (require.main === module) {
  if (process.argv.length !== 3) throw new Error('Supply only the path to the local private key.');
  recover(process.argv[2]);
}
module.exports = { readKey, openBuild };
