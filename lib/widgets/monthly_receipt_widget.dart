import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:music_app/core/data/daos/stats_dao.dart';
import 'package:music_app/data/services/audio_handler.dart';
import 'package:music_app/widgets/mini_player.dart';
import 'package:music_app/core/theme.dart';
import 'package:intl/intl.dart';
import 'package:audio_service/audio_service.dart';
import 'package:path_provider/path_provider.dart';

class MonthlyReceiptWidget extends StatefulWidget {
  final int mes;
  final int ano;
  final MyAudioHandler? audioHandler;
  final bool isPage; // Controla se renderiza como página (Scaffold) ou componente

  const MonthlyReceiptWidget({
    super.key, 
    required this.mes, 
    required this.ano, 
    this.audioHandler,
    this.isPage = true, // Por padrão é página, na HomeTab deve ser false
  });

  @override
  State<MonthlyReceiptWidget> createState() => _MonthlyReceiptWidgetState();
}

class _MonthlyReceiptWidgetState extends State<MonthlyReceiptWidget> {
  final GlobalKey _reciboKey = GlobalKey();

  /// Captura o widget do recibo e salva como imagem PNG
  Future<void> _exportarRecibo() async {
    try {
      final boundary = _reciboKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      // PixelRatio 3.0 garante nitidez para compartilhamento
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      final directory = await getApplicationDocumentsDirectory();
      final String fileName = 'aplay_receipt_${widget.mes}_${widget.ano}_${DateTime.now().millisecond}.png';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(pngBytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Recibo salvo em: ${file.path.split('/').last}"),
            backgroundColor: APlayColors.accent,
          ),
        );
      }
    } catch (e) {
      debugPrint("Erro ao exportar recibo: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    // Se não for página, retorna apenas o conteúdo para evitar erro de Scaffold aninhado
    if (!widget.isPage) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Text("RECIBO DO MÊS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          ),
          _buildReceiptContent(),
        ],
      );
    }

    return Scaffold(
      backgroundColor: APlayColors.background,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        RepaintBoundary(
                          key: _reciboKey,
                          child: _buildReceiptContent(),
                        ),
                        const SizedBox(height: 30),
                        _buildExportButton(),
                        const SizedBox(height: APlaySizes.miniPlayerHeight + 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          _buildFloatingMiniPlayer(),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      title: const Text("Meu Recibo Musical", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildReceiptContent() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: StatsDao.instance.getDadosRecibo(widget.mes, widget.ano),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Padding(
            padding: EdgeInsets.all(40.0),
            child: Text("Sem reproduções suficientes este mês.", style: TextStyle(color: Colors.white30)),
          ));
        }

        final musicas = snapshot.data!;
        final String dataFormatada = DateFormat('EEEE, d \'DE\' MMMM \'DE\' y', 'pt_BR').format(DateTime.now()).toUpperCase();

        return Center(
          child: Container(
            width: MediaQuery.of(context).size.width * 0.88,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 15)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("A-PLAY RECEIPT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 26, color: Colors.black, letterSpacing: -1)),
                const SizedBox(height: 4),
                Text(dataFormatada, style: const TextStyle(fontSize: 8, color: Colors.black54, fontWeight: FontWeight.w600)),
                const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(color: Colors.black, thickness: 1.5)),
                
                ...musicas.asMap().entries.map((entry) {
                  final index = (entry.key + 1).toString().padLeft(2, '0');
                  final m = entry.value;
                  return _buildItemRow(index, m['titulo'], m['artista'], m['plays'].toString());
                }),

                const Divider(color: Colors.black, thickness: 1.5, height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.qr_code_2_rounded, size: 55, color: Colors.black),
                    const SizedBox(width: 15),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("MÊS: ${widget.mes.toString().padLeft(2, '0')}/${widget.ano}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.black)),
                        const Text("GERADO PELO A-PLAY MUSIC", style: TextStyle(fontSize: 9, color: Colors.black87)),
                      ],
                    )
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildItemRow(String qty, String item, String artist, String plays) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(qty, style: const TextStyle(fontSize: 11, color: Colors.black, fontFamily: 'monospace')),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: Colors.black), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(artist.toUpperCase(), style: const TextStyle(fontSize: 9, color: Colors.black54, fontWeight: FontWeight.bold)),
            ],
          )),
          const SizedBox(width: 10),
          Text(plays, style: const TextStyle(fontSize: 12, color: Colors.black, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _buildExportButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: APlayColors.accent,
          foregroundColor: Colors.black,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
        ),
        icon: const Icon(Icons.ios_share_rounded, size: 20),
        label: const Text("SALVAR RECIBO COMO IMAGEM", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5)),
        onPressed: _exportarRecibo,
      ),
    );
  }

  Widget _buildFloatingMiniPlayer() {
    if (widget.audioHandler == null) return const SizedBox.shrink();
    return StreamBuilder<MediaItem?>(
      stream: widget.audioHandler!.mediaItem,
      builder: (context, snapshot) {
        final bool hasMedia = snapshot.hasData && snapshot.data != null;
        return AnimatedPositioned(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          left: 0, right: 0, bottom: hasMedia ? 0 : -150, 
          child: SafeArea(child: MiniPlayer(audioHandler: widget.audioHandler)),
        );
      },
    );
  }
}