// Only the encrypted device package is eligible for artifact upload.
const crypto = require('node:crypto');
const fs = require('node:fs');
const recipient = "-----BEGIN PUBLIC KEY-----\nMIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEArFEGctIR+LP4S77oSbj/\nFSm2vNS5r90DyGYcuTSgleJ9qhA/fhRryseHBlOtndj8xghVIX+i9LUiO1bmbeuW\nqjJEzdm6EdUMzosC6TWHqrXqEkKgQD/FOzT4sFwMSw62EADHA29eit9Bo7EQoABe\nQOFRtf9LPuoZRJ2p9CLma2sM393hg+31txttIQEXqyP6latjO8Yy1NWMSpyCqtHp\nqriESz3qAdhCyB15pawCBam8RvR8Ashv9J3YMjUwtRKYbiKaLf27KHaY8u/ZVzpN\nciWBVj/3+/VMl/EAluFQxDcYb/BnI5GztjCYtSD7Jcy6I/2BpBH5DusKqKFBas5N\nZ3TatyheKSROGvaAdj2zHa5Kl16H1MpW33lKfA5s+1YkBzWnOU9nSxUYiNMa43F5\n1LYexZBeXmGY1CgOBSacDSyP6LEjYtyiZUgg/VcGzA0K1SDE8oPi4LJPGmoH1Sro\nw87s80qxIG50DaBCYzWvdnitAyB981xjiLs7s616LeVxAgMBAAE=\n-----END PUBLIC KEY-----\n";
const key = crypto.randomBytes(32);
const nonce = crypto.randomBytes(12);
const cipher = crypto.createCipheriv('aes-256-gcm', key, nonce);
const wrappedKey = crypto.publicEncrypt({key: recipient, oaepHash: 'sha256'}, key);
const payload = Buffer.concat([cipher.update(fs.readFileSync(process.argv[2])), cipher.final()]);
fs.writeFileSync(process.argv[3], Buffer.concat([wrappedKey, nonce, cipher.getAuthTag(), payload]), {flag: 'wx'});
