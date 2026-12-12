import 'local_file_exists_stub.dart'
    if (dart.library.io) 'local_file_exists_io.dart' as platform;

bool localFileExists(String path) => platform.localFileExists(path);
