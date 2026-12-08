import '../../../../api/url.dart';
import '../../../../utils/data_global.dart';

void productAppSettings() {
  AppDataGlobal.environment = '';
  mainURL = urlConnectAPI["PROD"]!;
}
