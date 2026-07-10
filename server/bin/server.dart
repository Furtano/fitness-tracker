import 'dart:convert';
import 'dart:io';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:dbcrypt/dbcrypt.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

// ---------------------------------------------------------------------------
// Config
// ---------------------------------------------------------------------------

late final SecretKey _jwtKey;
late final Connection _db;
late final Map<String, String> _envFile;

const _defaultExerciseIconCode = 0xe3f3;
const _defaultExercises = [
  'Latzug',
  'Brustpresse',
  'Beinpresse',
  'Beinstrecker',
  'Beinbeuger',
  'Schulterpresse',
  'Rudermaschine',
  'Butterfly',
  'Reverse Butterfly',
  'Kabelzug',
  'Bauchmaschine',
  'Rückenstrecker',
  'Adduktorenmaschine',
  'Abduktorenmaschine',
  'Laufband',
  'Ergometer',
];

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------

Future<void> main(List<String> args) async {
  _envFile = _readDotEnv();
  _jwtKey = SecretKey(_env('JWT_SECRET') ?? 'fitness-tracker-dev-only-secret');

  final dbUrl = _env('DATABASE_URL');
  if (dbUrl == null) {
    stderr.writeln('ERROR: DATABASE_URL environment variable is required.');
    stderr.writeln('Example: DATABASE_URL=postgres://user:pass@host:5432/dbname');
    stderr.writeln('Tip: You can also put DATABASE_URL in server/.env');
    exit(1);
  }

  final sslMode = _parseSslMode(_env('DB_SSL_MODE'));

  final endpoint = _parseDatabaseEndpoint(dbUrl);
  try {
    _db = await Connection.open(
      endpoint,
      settings: ConnectionSettings(sslMode: sslMode),
    );
  } on SocketException catch (error) {
    stderr.writeln('ERROR: Could not connect to Postgres.');
    stderr.writeln('DATABASE_URL: $dbUrl');
    if (error.osError?.errorCode == 61) {
      stderr.writeln(
          'Reason: Connection refused. Start Postgres or update DATABASE_URL in server/.env.');
    } else if (error.osError?.errorCode == 8) {
      stderr.writeln(
          'Reason: Host name could not be resolved. Replace placeholder values like HOST/DBNAME in DATABASE_URL.');
    } else {
      stderr.writeln('Reason: ${error.message}');
    }
    exit(1);
  }

  await _migrate();

  final app = Router()
    ..post('/api/register', _register)
    ..post('/api/login', _login)
    ..get('/api/exercises', _guard(_getExercises))
    ..post('/api/exercises', _guard(_createExercise))
    ..delete('/api/exercises/<id>', _guardP(_deleteExercise))
    ..get('/api/exercises/<id>/entries', _guardP(_getEntries))
    ..post('/api/entries', _guard(_createEntry))
    ..delete('/api/entries/<id>', _guardP(_deleteEntry))
    ..get('/api/training-days', _guard(_getTrainingDays));

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_cors())
      .addHandler(app.call);

  final port = int.tryParse(args.firstOrNull ?? '') ?? 3000;
  HttpServer server;
  try {
    server = await io.serve(handler, InternetAddress.anyIPv4, port);
  } on SocketException catch (error) {
    stderr.writeln('ERROR: Could not bind HTTP server to port $port.');
    if (error.osError?.errorCode == 48) {
      stderr.writeln(
          'Reason: Address already in use. Stop the process on port $port or start with a different port.');
    } else {
      stderr.writeln('Reason: ${error.message}');
    }
    exit(1);
  }

  print('✓ Server läuft auf http://localhost:${server.port}');
}

String? _env(String key) => Platform.environment[key] ?? _envFile[key];

Map<String, String> _readDotEnv() {
  final scriptDir = File.fromUri(Platform.script).parent;
  final candidates = <File>[
    File('.env'),
    File('${scriptDir.parent.path}/.env'),
  ];

  final file = candidates.firstWhere(
    (f) => f.existsSync(),
    orElse: () => File(''),
  );
  if (file.path.isEmpty) return const {};

  final values = <String, String>{};
  for (final rawLine in file.readAsLinesSync()) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) continue;

    final normalized =
        line.startsWith('export ') ? line.substring(7).trimLeft() : line;
    final sep = normalized.indexOf('=');
    if (sep <= 0) continue;

    final key = normalized.substring(0, sep).trim();
    var value = normalized.substring(sep + 1).trim();
    if (value.length >= 2 &&
        ((value.startsWith('"') && value.endsWith('"')) ||
            (value.startsWith("'") && value.endsWith("'")))) {
      value = value.substring(1, value.length - 1);
    }

    values[key] = value;
  }

  return values;
}

Endpoint _parseDatabaseEndpoint(String dbUrl) {
  Uri uri;
  try {
    uri = Uri.parse(dbUrl);
  } on FormatException {
    stderr.writeln('ERROR: DATABASE_URL is not a valid URI.');
    stderr.writeln('Expected format: postgres://user:pass@host:5432/dbname');
    exit(1);
  }

  final database = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first;
  final userInfo = uri.userInfo.split(':');
  final username = userInfo.firstOrNull ?? '';
  final password = userInfo.length > 1 ? userInfo.sublist(1).join(':') : '';
  final normalizedHost = uri.host.toLowerCase();
  final normalizedDatabase = database.toLowerCase();
  final normalizedUsername = username.toLowerCase();
  final normalizedPassword = password.toLowerCase();
  final placeholderValues = {
    'host',
    'dbname',
    'user',
    'pass',
    'password',
  };

  if (uri.scheme != 'postgres' && uri.scheme != 'postgresql') {
    stderr.writeln('ERROR: DATABASE_URL must start with postgres:// or postgresql://');
    exit(1);
  }

  if (normalizedHost.isEmpty ||
      normalizedDatabase.isEmpty ||
      normalizedUsername.isEmpty ||
      normalizedPassword.isEmpty ||
      placeholderValues.contains(normalizedHost) ||
      placeholderValues.contains(normalizedDatabase) ||
      placeholderValues.contains(normalizedUsername) ||
      placeholderValues.contains(normalizedPassword)) {
    stderr.writeln('ERROR: DATABASE_URL is incomplete or still uses placeholders.');
    stderr.writeln('Current value: $dbUrl');
    stderr.writeln(
        'Expected format: postgres://user:pass@host:5432/dbname');
    stderr.writeln('Tip: Update server/.env with your real Postgres credentials.');
    exit(1);
  }

  return Endpoint(
    host: uri.host,
    port: uri.hasPort ? uri.port : 5432,
    database: database,
    username: username,
    password: password,
  );
}

SslMode _parseSslMode(String? raw) {
  switch ((raw ?? 'require').trim().toLowerCase()) {
    case 'disable':
      return SslMode.disable;
    case 'verifyfull':
    case 'verify_full':
    case 'verify-full':
      return SslMode.verifyFull;
    case 'require':
      return SslMode.require;
    default:
      stderr.writeln(
          'WARN: Unknown DB_SSL_MODE="$raw". Using "require". Valid: require, disable, verifyFull.');
      return SslMode.require;
  }
}

// ---------------------------------------------------------------------------
// DB schema
// ---------------------------------------------------------------------------

Future<void> _migrate() async {
  await _db.execute('''
    CREATE TABLE IF NOT EXISTS users (
      id SERIAL PRIMARY KEY,
      email TEXT UNIQUE NOT NULL,
      password_hash TEXT NOT NULL
    )
  ''');
  await _db.execute('''
    CREATE TABLE IF NOT EXISTS exercises (
      id SERIAL PRIMARY KEY,
      user_id INTEGER NOT NULL REFERENCES users(id),
      name TEXT NOT NULL,
      icon_code INTEGER NOT NULL
    )
  ''');
  await _db.execute('''
    CREATE TABLE IF NOT EXISTS workout_entries (
      id SERIAL PRIMARY KEY,
      user_id INTEGER NOT NULL REFERENCES users(id),
      exercise_id INTEGER NOT NULL REFERENCES exercises(id),
      weight REAL NOT NULL,
      reps INTEGER NOT NULL DEFAULT 0,
      date TEXT NOT NULL
    )
  ''');
}

// ---------------------------------------------------------------------------
// CORS – erlaubt dem Flutter-Web-Client (anderer Port) Zugriff
// ---------------------------------------------------------------------------

const _corsH = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
};

Middleware _cors() => (Handler h) => (Request req) async {
      if (req.method == 'OPTIONS') return Response.ok('', headers: _corsH);
      return (await h(req)).change(headers: _corsH);
    };

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Response _json(Object data, [int code = 200]) => Response(code,
    body: jsonEncode(data), headers: {'content-type': 'application/json'});

Response _err(String msg, [int code = 400]) => _json({'error': msg}, code);

Future<Map<String, dynamic>> _body(Request r) async =>
    jsonDecode(await r.readAsString()) as Map<String, dynamic>;

String _makeToken(int uid) =>
    JWT({'sub': uid}).sign(_jwtKey, expiresIn: const Duration(days: 90));

int _uid(Request r) {
  final a = r.headers['authorization'];
  if (a == null || !a.startsWith('Bearer ')) throw _AuthErr();
  final jwt = JWT.verify(a.substring(7), _jwtKey);
  return (jwt.payload as Map)['sub'] as int;
}

class _AuthErr implements Exception {}

/// Wrap handler – no path params
Function _guard(Future<Response> Function(Request, int) fn) =>
    (Request r) async {
      try {
        return await fn(r, _uid(r));
      } on _AuthErr {
        return _err('Nicht autorisiert', 401);
      }
    };

/// Wrap handler – one path param
Function _guardP(Future<Response> Function(Request, int, String) fn) =>
    (Request r, String p) async {
      try {
        return await fn(r, _uid(r), p);
      } on _AuthErr {
        return _err('Nicht autorisiert', 401);
      }
    };

// ---------------------------------------------------------------------------
// Auth
// ---------------------------------------------------------------------------

Future<Response> _register(Request req) async {
  final b = await _body(req);
  final email = (b['email'] as String?)?.trim().toLowerCase();
  final pw = b['password'] as String?;

  if (email == null || email.isEmpty || pw == null || pw.length < 6) {
    return _err('E-Mail und Passwort (mind. 6 Zeichen) nötig.');
  }
  final existing = await _db.execute(
      Sql.named('SELECT 1 FROM users WHERE email=@email'),
      parameters: {'email': email});
  if (existing.isNotEmpty) {
    return _err('E-Mail bereits vergeben.', 409);
  }

  final hash = DBCrypt().hashpw(pw, DBCrypt().gensalt());
  final result = await _db.execute(
      Sql.named(
          'INSERT INTO users(email, password_hash) VALUES(@email, @hash) RETURNING id'),
      parameters: {'email': email, 'hash': hash});
  final uid = result.first.toColumnMap()['id'] as int;
  await _seedDefaultExercises(uid);
  return _json({'token': _makeToken(uid)});
}

Future<void> _seedDefaultExercises(int uid) async {
  for (final name in _defaultExercises) {
    await _db.execute(
        Sql.named(
            'INSERT INTO exercises(user_id, name, icon_code) VALUES(@uid, @name, @iconCode)'),
        parameters: {
          'uid': uid,
          'name': name,
          'iconCode': _defaultExerciseIconCode,
        });
  }
}

Future<Response> _login(Request req) async {
  final b = await _body(req);
  final email = (b['email'] as String?)?.trim().toLowerCase();
  final pw = b['password'] as String?;

  if (email == null || pw == null) return _err('E-Mail und Passwort nötig.');
  final rows = await _db.execute(
      Sql.named('SELECT id, password_hash FROM users WHERE email=@email'),
      parameters: {'email': email});
  if (rows.isEmpty) return _err('Nutzer nicht gefunden.', 401);
  final row = rows.first.toColumnMap();
  if (!DBCrypt().checkpw(pw, row['password_hash'] as String)) {
    return _err('Falsches Passwort.', 401);
  }
  return _json({'token': _makeToken(row['id'] as int)});
}

// ---------------------------------------------------------------------------
// Exercises
// ---------------------------------------------------------------------------

Future<Response> _getExercises(Request req, int uid) async {
  final rows = await _db.execute(
      Sql.named(
          'SELECT id, name, icon_code FROM exercises WHERE user_id=@uid ORDER BY name'),
      parameters: {'uid': uid});
  return _json([
    for (final r in rows)
      () {
        final m = r.toColumnMap();
        return {'id': m['id'], 'name': m['name'], 'iconCode': m['icon_code']};
      }()
  ]);
}

Future<Response> _createExercise(Request req, int uid) async {
  final b = await _body(req);
  final result = await _db.execute(
      Sql.named(
          'INSERT INTO exercises(user_id, name, icon_code) VALUES(@uid, @name, @iconCode) RETURNING id'),
      parameters: {'uid': uid, 'name': b['name'], 'iconCode': b['iconCode']});
  return _json({'id': result.first.toColumnMap()['id']});
}

Future<Response> _deleteExercise(Request req, int uid, String id) async {
  final eid = int.tryParse(id);
  if (eid == null) return _err('Ungültige ID');
  await _db.execute(
      Sql.named(
          'DELETE FROM workout_entries WHERE exercise_id=@eid AND user_id=@uid'),
      parameters: {'eid': eid, 'uid': uid});
  await _db.execute(
      Sql.named('DELETE FROM exercises WHERE id=@eid AND user_id=@uid'),
      parameters: {'eid': eid, 'uid': uid});
  return _json({'ok': true});
}

// ---------------------------------------------------------------------------
// Workout Entries
// ---------------------------------------------------------------------------

Future<Response> _getEntries(Request req, int uid, String exerciseId) async {
  final eid = int.tryParse(exerciseId);
  if (eid == null) return _err('Ungültige ID');
  final rows = await _db.execute(
      Sql.named(
          'SELECT id, exercise_id, weight, reps, date FROM workout_entries '
          'WHERE user_id=@uid AND exercise_id=@eid ORDER BY date'),
      parameters: {'uid': uid, 'eid': eid});
  return _json([
    for (final r in rows)
      () {
        final m = r.toColumnMap();
        return {
          'id': m['id'],
          'exerciseId': m['exercise_id'],
          'weight': m['weight'],
          'reps': m['reps'],
          'date': m['date'],
        };
      }()
  ]);
}

Future<Response> _createEntry(Request req, int uid) async {
  final b = await _body(req);
  final result = await _db.execute(
      Sql.named(
          'INSERT INTO workout_entries(user_id, exercise_id, weight, reps, date) '
          'VALUES(@uid, @exerciseId, @weight, @reps, @date) RETURNING id'),
      parameters: {
        'uid': uid,
        'exerciseId': b['exerciseId'],
        'weight': b['weight'],
        'reps': b['reps'],
        'date': b['date'],
      });
  return _json({'id': result.first.toColumnMap()['id']});
}

Future<Response> _deleteEntry(Request req, int uid, String id) async {
  final eid = int.tryParse(id);
  if (eid == null) return _err('Ungültige ID');
  await _db.execute(
      Sql.named(
          'DELETE FROM workout_entries WHERE id=@eid AND user_id=@uid'),
      parameters: {'eid': eid, 'uid': uid});
  return _json({'ok': true});
}

// ---------------------------------------------------------------------------
// Training Days
// ---------------------------------------------------------------------------

Future<Response> _getTrainingDays(Request req, int uid) async {
  final rows = await _db.execute(
      Sql.named(
          'SELECT DISTINCT date FROM workout_entries WHERE user_id=@uid'),
      parameters: {'uid': uid});
  return _json([for (final r in rows) r.toColumnMap()['date']]);
}
