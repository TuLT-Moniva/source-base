import '../../../../api/url.dart';
import '../../../../utils/data_global.dart';

void productAppSettings() {
  AppDataGlobal.environment = 'PROD';
  mainURL = urlConnectAPI["PROD"]!;
}
