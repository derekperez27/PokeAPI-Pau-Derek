import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const PokeSearchApp());
}

class PokeSearchApp extends StatelessWidget {
  const PokeSearchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pokémon Search',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const PokeSearchScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class PokeSearchScreen extends StatefulWidget {
  const PokeSearchScreen({super.key});

  @override
  State<PokeSearchScreen> createState() => _PokeSearchScreenState();
}

class _PokeSearchScreenState extends State<PokeSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  Pokemon? _pokemon;

  Future<void> _searchPokemon() async {
    final query = _controller.text.trim().toLowerCase();
    if (query.isEmpty) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _pokemon = null;
    });
    try {
      final response = await http.get(Uri.parse('https://pokeapi.co/api/v2/pokemon/$query'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _pokemon = Pokemon.fromJson(data);
        });
      } else {
        setState(() {
          _errorMessage = 'Pokémon no encontrado.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error de red o formato de datos.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.yellow[700],
        elevation: 6,
        title: const Text(
          'Pokedex Pau i Derek',
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontWeight: FontWeight.bold,
            fontSize: 26,
            color: Color(0xFF3B4CCA), // Azul Pokémon
            letterSpacing: 1.5,
            shadows: [
              Shadow(
                blurRadius: 4,
                color: Colors.black26,
                offset: Offset(2, 2),
              ),
            ],
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/Pikachu-Pokemon-Background.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Container(
            color: Colors.white.withOpacity(0.80),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        decoration: const InputDecoration(
                          labelText: 'Nombre o número de Pokédex',
                        ),
                        onSubmitted: (_) => _searchPokemon(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _searchPokemon,
                      child: const Text('Buscar'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (_isLoading)
                  const CircularProgressIndicator(),
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red, fontSize: 16),
                    ),
                  ),
                if (_pokemon != null) ...[
                  GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => MovesDialog(pokemonName: _pokemon!.name),
                      );
                    },
                    child: PokemonInfo(pokemon: _pokemon!),
                  ),
                  EvolutionInfo(pokemonId: _pokemon!.id, pokemonName: _pokemon!.name),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Pokemon {
  final int id;
  final String name;
  final String imageUrl;
  final List<String> types;
  final int height;
  final int weight;

  Pokemon({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.types,
    required this.height,
    required this.weight,
  });

  factory Pokemon.fromJson(Map<String, dynamic> json) {
    return Pokemon(
      id: json['id'],
      name: json['name'],
      imageUrl: json['sprites']['front_default'] ?? '',
      types: (json['types'] as List)
          .map((t) => t['type']['name'] as String)
          .toList(),
      height: json['height'],
      weight: json['weight'],
    );
  }
}

class PokemonInfo extends StatelessWidget {
  final Pokemon pokemon;
  const PokemonInfo({super.key, required this.pokemon});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pokemon.imageUrl.isNotEmpty)
              Image.network(
                pokemon.imageUrl,
                height: 120,
                width: 120,
                fit: BoxFit.contain,
              ),
            const SizedBox(height: 12),
            Text(
              '${pokemon.name[0].toUpperCase()}${pokemon.name.substring(1)}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text('N.º Pokédex: ${pokemon.id}'),
            Text('Tipos: ${pokemon.types.join(', ')}'),
            Text('Altura: ${pokemon.height / 10} m'),
            Text('Peso: ${pokemon.weight / 10} kg'),
          ],
        ),
      ),
    );
  }
}

class Move {
  final String nameEn;
  final String nameEs;
  final String type; // physical, special, status

  Move({required this.nameEn, required this.nameEs, required this.type});
}

class MovesDialog extends StatefulWidget {
  final String pokemonName;
  const MovesDialog({super.key, required this.pokemonName});

  @override
  State<MovesDialog> createState() => _MovesDialogState();
}

class _MovesDialogState extends State<MovesDialog> {
  bool _loading = true;
  String? _error;
  List<Move> _moves = [];

  @override
  void initState() {
    super.initState();
    _fetchMoves();
  }

  Future<void> _fetchMoves() async {
    setState(() {
      _loading = true;
      _error = null;
      _moves = [];
    });
    try {
      final response = await http.get(Uri.parse('https://pokeapi.co/api/v2/pokemon/${widget.pokemonName}'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final movesRaw = (data['moves'] as List)
            .map((m) => m['move']['url'] as String)
            .toList();
        final moves = <Move>[];
        for (final url in movesRaw) {
          final moveResp = await http.get(Uri.parse(url));
          if (moveResp.statusCode == 200) {
            final moveData = json.decode(moveResp.body);
            // Nombre en español
            String nameEs = moveData['names']?.firstWhere(
              (n) => n['language']['name'] == 'es',
              orElse: () => {'name': moveData['name']},
            )['name'];
            // Tipo de movimiento
            String damageClass = moveData['damage_class']['name'];
            String type;
            if (damageClass == 'physical') {
              type = 'physical';
            } else if (damageClass == 'special') {
              type = 'special';
            } else {
              type = 'status';
            }
            moves.add(Move(
              nameEn: moveData['name'],
              nameEs: nameEs,
              type: type,
            ));
          }
        }
        setState(() {
          _moves = moves;
        });
      } else {
        setState(() {
          _error = 'No se pudieron cargar los movimientos.';
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error de red.';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Color _getBgColor(String type) {
    switch (type) {
      case 'physical':
        return Colors.red[200]!;
      case 'special':
        return Colors.blue[200]!;
      case 'status':
        return Colors.green[200]!;
      default:
        return Colors.grey[200]!;
    }
  }

  String _getIconAsset(String type) {
    switch (type) {
      case 'physical':
        return 'assets/Icono fisico.png';
      case 'special':
        return 'assets/icono especial.png';
      case 'status':
        return 'assets/Icono estado.png';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Movimientos'),
      content: SizedBox(
        width: 320,
        height: 350,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Text(_error!, style: const TextStyle(color: Colors.red))
                : _moves.isEmpty
                    ? const Text('No hay movimientos.')
                    : ListView.builder(
                        itemCount: _moves.length,
                        itemBuilder: (context, i) {
                          final move = _moves[i];
                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: _getBgColor(move.type),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: ListTile(
                              leading: move.type != ''
                                  ? Image.asset(_getIconAsset(move.type), width: 32, height: 32)
                                  : null,
                              title: Text(move.nameEs, style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          );
                        },
                      ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}

class EvolutionInfo extends StatefulWidget {
  final int pokemonId;
  final String pokemonName;
  const EvolutionInfo({super.key, required this.pokemonId, required this.pokemonName});

  @override
  State<EvolutionInfo> createState() => _EvolutionInfoState();
}

class _EvolutionInfoState extends State<EvolutionInfo> {
  bool _loading = true;
  String? _error;
  List<_EvolutionStep> _evolutions = [];

  @override
  void initState() {
    super.initState();
    _fetchEvolution();
  }

  Future<void> _fetchEvolution() async {
    setState(() {
      _loading = true;
      _error = null;
      _evolutions = [];
    });
    try {
      // 1. Obtener species
      final speciesResp = await http.get(Uri.parse('https://pokeapi.co/api/v2/pokemon-species/${widget.pokemonId}/'));
      if (speciesResp.statusCode != 200) {
        setState(() { _error = 'No se pudo cargar la evolución.'; });
        return;
      }
      final speciesData = json.decode(speciesResp.body);
      final evoUrl = speciesData['evolution_chain']['url'];
      // 2. Obtener cadena de evolución
      final evoResp = await http.get(Uri.parse(evoUrl));
      if (evoResp.statusCode != 200) {
        setState(() { _error = 'No se pudo cargar la evolución.'; });
        return;
      }
      final evoData = json.decode(evoResp.body);
      // 3. Parsear cadena de evolución
      final chain = evoData['chain'];
      final steps = <_EvolutionStep>[];
      void parseChain(dynamic node, [String? trigger]) {
        final name = node['species']['name'];
        final url = node['species']['url'];
        final id = int.parse(url.split('/')..removeLast().last);
        String? evoTrigger;
        if (node['evolution_details'] != null && node['evolution_details'].isNotEmpty) {
          final detail = node['evolution_details'][0];
          if (detail['trigger'] != null) {
            evoTrigger = _parseTrigger(detail);
          }
        }
        steps.add(_EvolutionStep(id: id, name: name, trigger: evoTrigger));
        if (node['evolves_to'] != null && node['evolves_to'].isNotEmpty) {
          for (final next in node['evolves_to']) {
            parseChain(next);
          }
        }
      }
      parseChain(chain);
      // 4. Buscar la posición del Pokémon actual
      int idx = steps.indexWhere((e) => e.name == widget.pokemonName);
      if (idx == -1 || idx == steps.length - 1) {
        setState(() { _evolutions = []; _loading = false; });
        return;
      }
      // 5. Mostrar solo la evolución siguiente
      setState(() {
        _evolutions = [steps[idx], steps[idx + 1]];
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = 'Error de red.'; _loading = false; });
    }
  }

  String _parseTrigger(Map detail) {
    if (detail['trigger'] == null) return '';
    final trigger = detail['trigger']['name'];
    if (trigger == 'level-up') {
      return detail['min_level'] != null ? 'Nivel ${detail['min_level']}' : 'Subir de nivel';
    } else if (trigger == 'trade') {
      return 'Intercambio';
    } else if (trigger == 'use-item') {
      return detail['item'] != null ? 'Usar ${detail['item']['name']}' : 'Usar objeto';
    } else if (trigger == 'shed') {
      return 'Shed';
    }
    return trigger;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null || _evolutions.length < 2) {
      return const SizedBox.shrink();
    }
    final current = _evolutions[0];
    final next = _evolutions[1];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _EvolutionCard(step: current),
          const Icon(Icons.arrow_forward, size: 40, color: Colors.grey),
          _EvolutionCard(step: next, showTrigger: true),
        ],
      ),
    );
  }
}

class _EvolutionStep {
  final int id;
  final String name;
  final String? trigger;
  _EvolutionStep({required this.id, required this.name, this.trigger});
}

class _EvolutionCard extends StatelessWidget {
  final _EvolutionStep step;
  final bool showTrigger;
  const _EvolutionCard({required this.step, this.showTrigger = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          backgroundColor: Colors.white,
          backgroundImage: NetworkImage('https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/${step.id}.png'),
        ),
        const SizedBox(height: 8),
        Text(
          '${step.name[0].toUpperCase()}${step.name.substring(1)}\nN.º ${step.id.toString().padLeft(4, '0')}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        if (showTrigger && step.trigger != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blueGrey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                step.trigger!,
                style: const TextStyle(fontSize: 13, color: Colors.black87),
              ),
            ),
          ),
      ],
    );
  }
}
