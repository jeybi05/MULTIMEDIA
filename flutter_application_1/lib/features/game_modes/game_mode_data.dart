part of '../../main.dart';

enum _ManagedGame {
  catcher('Waste Catcher', Color(0xFFA65319)),
  maze('Maze Waste Sorting', Color(0xFF217352)),
  quiz('Eco Quiz', Color(0xFF6541A2));

  const _ManagedGame(this.nameOnMenu, this.color);
  final String nameOnMenu;
  final Color color;
}

typedef _GameJson = Map<String, Object?>;
typedef _GameLevelRecord = ({
  String id,
  String title,
  int stage,
  bool published,
  _GameJson settings,
});

_GameJson _gameObject(Object? value) => value is _GameJson ? value : const {};
List<Object?> _gameList(Object? value) =>
    value is List<Object?> ? value : const [];

class _GameCatalog {
  const _GameCatalog(this.data, [this.wasteLibrary, this.quizBank]);

  final _GameJson data;
  final _WasteLibrary? wasteLibrary;
  final _QuizBank? quizBank;

  static Future<_GameCatalog?> load() async {
    try {
      final source = await rootBundle.load(
        'assets/expedition/games/game_catalog.json',
      );
      final json = _gameObject(
        jsonDecode(utf8.decode(Uint8List.sublistView(source))),
      );
      return json['games'] == null ? null : _GameCatalog(json);
    } on Exception {
      return null;
    } on FlutterError {
      return null;
    }
  }

  _GameJson _entry(_ManagedGame game) =>
      _gameObject(_gameObject(data['games'])[game.name]);
  _GameJson general(_ManagedGame game) => _gameObject(_entry(game)['general']);

  List<_GameLevelRecord> levels(_ManagedGame game) => [
    for (final raw in _gameList(_entry(game)['levels']))
      if (_gameObject(raw) case {
        'id': final String id,
        'title': final String title,
        'stage': final int stage,
      })
        (
          id: id,
          title: title,
          stage: stage,
          published: _gameObject(raw)['published'] == true,
          settings: _gameObject(_gameObject(raw)['settings']),
        ),
  ];

  _GameJson get formats => _gameObject(data['quizFormats']);
  _GameJson get topics => _gameObject(data['quizTopics']);
  _GameJson get themes => _gameObject(data['mazeThemes']);
  List<_GameJson> itemsFor(_ManagedGame game) =>
      wasteLibrary?.gameItems(game) ??
      _gameList(data['items']).map(_gameObject).toList();
  List<_GameJson> get questions => quizBank == null
      ? _quizOptions(data['questions'])
      : usableQuizQuestions(quizBank!.published);

  List<_GameJson> usableQuizQuestions(List<_GameJson> questions) {
    final items = wasteLibrary?.items;
    if (items == null) return questions;
    bool hasImage(Object? id) =>
        items[id]?.active == true && items[id]!.text('image').isNotEmpty;
    return questions
        .where(
          (question) =>
              (question['itemId'] == null || hasImage(question['itemId'])) &&
              (_quizText(question, 'kind') != 'matching' ||
                  _gameObject(_gameObject(question['task'])['answers']).keys
                      .every(hasImage)),
        )
        .toList();
  }
}

class _GameService {
  const _GameService(this.endpoint, this.client) : database = null;
  const _GameService.supabase(this.database) : endpoint = '', client = null;

  final SupabaseClient? database;

  final String endpoint;
  final http.Client? client;

  Uri _uri(_ManagedGame game) {
    final uri = Uri.base.resolve(endpoint);
    if (uri.host.isEmpty || (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const FormatException('Expected an HTTP game service endpoint.');
    }
    return uri.replace(
      pathSegments: [
        ...uri.pathSegments.where((segment) => segment.isNotEmpty),
        game.name,
      ],
    );
  }

  Future<_GameJson?> fetch(_ManagedGame game) async {
    try {
      if (database case final connection?) {
        final payload = await connection.rpc('ecosort_game_admin', params: {'mode_id': game.name})
            .timeout(const Duration(seconds: 15));
        return payload is _GameJson ? payload : null;
      }
      final response = await (client?.get ?? http.get)(
        _uri(game),
        headers: const {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final result = jsonDecode(utf8.decode(response.bodyBytes));
        if (result is _GameJson) return result;
      }
    } on Exception {
      return null;
    }
    return null;
  }

  Future<bool> save(_ManagedGame game, _GameJson patch) async {
    try {
      if (database case final connection?) {
        return await connection.rpc('ecosort_game_admin_save', params: {
          'mode_id': game.name, 'patch': patch,
        }).timeout(const Duration(seconds: 15)) == true;
      }
      final response = await (client?.patch ?? http.patch)(
        _uri(game),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(patch),
      ).timeout(const Duration(seconds: 15));
      return response.statusCode >= 200 && response.statusCode < 300;
    } on Exception {
      return false;
    }
  }
}
