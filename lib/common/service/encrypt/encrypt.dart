import 'package:encrypt/encrypt.dart';

class AESHelper {
  final Encrypter encrypter;
  final Key key;

  AESHelper(String keyString)
      : key = Key.fromUtf8(keyString.padRight(16).substring(0, 16)), // 128-bit key
        encrypter = Encrypter(AES(
          Key.fromUtf8(keyString.padRight(16).substring(0, 16)),
          mode: AESMode.ecb,
          padding: 'PKCS7',
        ));

  String encryptText(String plainText) {
    final encrypted = encrypter.encrypt(plainText);
    return encrypted.base64;
  }

  String decryptText(String encryptedBase64) {
    try {
      final decrypted = encrypter.decrypt64(encryptedBase64);
      return decrypted;
    }catch(_){
      return encryptedBase64;
    }
  }
}
