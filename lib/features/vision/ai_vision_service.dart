import '../../db/app_database.dart';

class AiVisionService {
  final AppDatabase? db;
  final String? apiKey;
  final Uri? visionEndpoint;
  final String Function()? authTokenProvider;

  const AiVisionService({
    this.db,
    this.apiKey,
    this.visionEndpoint,
    this.authTokenProvider,
  });

  Future<String> scanLabel(String imagePath) async {
    return '';
  }
}
