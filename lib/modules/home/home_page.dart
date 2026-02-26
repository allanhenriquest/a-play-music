import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_app/core/theme.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/data/services/audio_scanner.dart';
import 'package:music_app/widgets/mini_player.dart';
import 'package:music_app/widgets/tracks_view.dart';
import 'package:music_app/widgets/albums_view.dart';
import 'package:music_app/widgets/artist_view.dart'; 
import 'package:music_app/widgets/home_tab.dart'; 
import 'package:music_app/widgets/playlists_view.dart';
import 'package:music_app/widgets/year_wrapped_widget.dart';
import 'package:music_app/core/data/daos/music_dao.dart';
import 'package:music_app/core/data/daos/stats_dao.dart';
import 'package:music_app/data/models/music.dart';
import 'package:music_app/widgets/time_machine_section.dart';

// Importações do Menu Lateral
import 'package:music_app/widgets/liked_songs_section.dart';
import 'package:music_app/widgets/monthly_receipt_widget.dart';

class HomePage extends StatefulWidget {
  final MyAudioHandler audioHandler;

  const HomePage({super.key, required this.audioHandler});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  String _termoBusca = "";
  MusicSortOrder _ordemAtual = MusicSortOrder.tituloAsc;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: APlayColors.background,
      drawer: _buildDrawer(context),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                _buildAppBar(),
                _buildTabBar(),
                Expanded(
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: MusicDao.instance.getMusicasFiltradas(
                      busca: _termoBusca, 
                      ordem: _ordemAtual
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: APlayColors.accent));
                      }
                      
                      final listaMaps = snapshot.data ?? [];
                      final listaMusicas = listaMaps.map((m) => Musica.fromMap(m)).toList();

                      return TabBarView(
                        controller: _tabController,
                        children: [
                          HomeTab(audioHandler: widget.audioHandler, musicas: listaMusicas),
                          TracksView(audioHandler: widget.audioHandler, musicas: listaMusicas),
                          AlbumsView(audioHandler: widget.audioHandler, termoBusca: _termoBusca, ordem: _ordemAtual),
                          PlaylistsView(audioHandler: widget.audioHandler),
                          ArtistsView(audioHandler: widget.audioHandler),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            _buildFloatingMiniPlayer(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (!_isSearching)
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 28),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                ),
                const SizedBox(width: 8),
                const Text('A-Play', style: TextStyle(color: APlayColors.accent, fontSize: 24, fontWeight: FontWeight.bold)),
              ],
            )
          else
            Expanded(
              child: TextField(
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: "O que você quer ouvir?",
                  hintStyle: TextStyle(color: Colors.grey, fontSize: 18),
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _termoBusca = value),
              ),
            ),
          Row(
            children: [
              IconButton(
                icon: Icon(_isSearching ? Icons.close : Icons.search, color: Colors.white),
                onPressed: () => setState(() {
                  _isSearching = !_isSearching;
                  if (!_isSearching) _termoBusca = "";
                }),
              ),
              PopupMenuButton<MusicSortOrder>(
                icon: const Icon(Icons.sort_rounded, color: Colors.white),
                onSelected: (ordem) => setState(() => _ordemAtual = ordem),
                color: APlayColors.surface,
                itemBuilder: (context) => [
                  const PopupMenuItem(value: MusicSortOrder.tituloAsc, child: Text("Título (A-Z)")),
                  const PopupMenuItem(value: MusicSortOrder.tituloDesc, child: Text("Título (Z-A)")),
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: MusicSortOrder.artistaAsc, child: Text("Artista (A-Z)")),
                  const PopupMenuItem(value: MusicSortOrder.artistaDesc, child: Text("Artista (Z-A)")),
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: MusicSortOrder.albumAsc, child: Text("Álbum (A-Z)")),
                  const PopupMenuItem(value: MusicSortOrder.albumDesc, child: Text("Álbum (Z-A)")),
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: MusicSortOrder.lancamentoRecente, child: Text("Lançamento (Mais recente)")),
                  const PopupMenuItem(value: MusicSortOrder.lancamentoAntigo, child: Text("Lançamento (Mais antigo)")),
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: MusicSortOrder.maisOuvidas, child: Text("Suas mais ouvidas")),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return TabBar(
      controller: _tabController,
      indicatorColor: APlayColors.accent,
      labelColor: Colors.white,
      unselectedLabelColor: Colors.grey,
      indicatorSize: TabBarIndicatorSize.label,
      isScrollable: true,
      tabs: const [
        Tab(text: 'Início'),
        Tab(text: 'Faixas'),
        Tab(text: 'Álbuns'),
        Tab(text: 'Playlists'),
        Tab(text: 'Artistas'),
      ],
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: APlayColors.background,
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: APlayColors.surface),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // CORREÇÃO: Container com padding para evitar que a logo branca fique expandida demais
                Container(
                  width: 90,
                  height: 90,
                  padding: const EdgeInsets.all(12), // Espaço vazio em volta da logo
                  child: Image.asset(
                    'assets/icons/A-playWhite.png', 
                    fit: BoxFit.contain, // Garante que a imagem cabe inteira e não é cortada
                  ),
                ),
                const SizedBox(height: 8),
                const Text('A-PLAY MUSIC', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1.5)),
              ],
            ),
          ),
          
          // 1. MÚSICAS CURTIDAS
          ListTile(
            leading: const Icon(Icons.favorite_rounded, color: Colors.redAccent),
            title: const Text("Músicas Curtidas", style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => LikedSongsSection(
                    audioHandler: widget.audioHandler,
                  ),
                ),
              );
            },
          ),

          // 2. RECIBO MENSAL
          ListTile(
            leading: const Icon(Icons.receipt_long_rounded, color: Colors.yellowAccent),
            title: const Text("Recibo Mensal", style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              final agora = DateTime.now();
              Navigator.push(
                context, 
                MaterialPageRoute(
                  builder: (context) => MonthlyReceiptWidget(
                    mes: agora.month, 
                    ano: agora.year,
                    audioHandler: widget.audioHandler,
                  )
                )
              );
            },
          ),

          const Divider(color: Colors.white10),

          ListTile(
            leading: const Icon(Icons.sync_rounded, color: Colors.greenAccent),
            title: const Text("Sincronizar Biblioteca", style: TextStyle(color: Colors.white)),
            onTap: () async {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("A atualizar biblioteca...")));
              await AudioScanner().scanMusicas();
              setState(() {}); 
            },
          ),
          ListTile(
            leading: const Icon(Icons.auto_graph_rounded, color: Colors.orangeAccent),
            title: const Text("Sua Retrospectiva", style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              _abrirWrapped(context, DateTime.now().year);
            },
          ),

          const Divider(color: Colors.white10),
          
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text("MÁQUINA DO TEMPO", style: TextStyle(color: Colors.blueGrey, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: StatsDao.instance.getMesesDisponiveis(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: APlayColors.accent));
                
                final meses = snapshot.data!;
                if (meses.isEmpty) {
                  return const Center(child: Text("Nenhum histórico disponível", style: TextStyle(color: Colors.white54)));
                }

                return ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: meses.length,
                  itemBuilder: (context, index) {
                    final int m = int.parse(meses[index]['mes']);
                    final int a = int.parse(meses[index]['ano']);
                    return ListTile(
                      leading: const Icon(Icons.history_toggle_off_rounded, color: Colors.white38),
                      title: Text("${_obterNomeMes(m)} $a", style: const TextStyle(color: Colors.white)),
                      onTap: () {
                        Navigator.pop(context);
                        _abrirHistorico(context, m, a);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _abrirWrapped(BuildContext context, int ano) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: APlayColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent, 
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(child: YearWrappedWidget(ano: ano)),
          ),
        ),
      ),
    );
  }

  void _abrirHistorico(BuildContext context, int mes, int ano) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: APlayColors.background,
          body: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    AppBar(
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      leading: IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      title: Text(
                        "${_obterNomeMes(mes)} $ano", 
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: TimeMachineSection(
                          audioHandler: widget.audioHandler, 
                          mes: mes, 
                          ano: ano
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _buildFloatingMiniPlayer(),
            ],
          ),
        ),
      ),
    );
  }

  String _obterNomeMes(int mes) {
    const meses = ["Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho", "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"];
    return meses[mes - 1];
  }

  Widget _buildFloatingMiniPlayer() {
    return StreamBuilder<MediaItem?>(
      stream: widget.audioHandler.mediaItem,
      builder: (context, snapshot) {
        final bool hasMedia = snapshot.hasData && snapshot.data != null;
        return AnimatedPositioned(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          left: 0,
          right: 0,
          bottom: hasMedia ? 0 : -150, 
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: hasMedia 
                  ? MiniPlayer(audioHandler: widget.audioHandler)
                  : const SizedBox(height: 90), 
            ),
          ),
        );
      },
    );
  }
}