import 'package:flutter/material.dart';
import 'package:music_app/core/data/daos/music_dao.dart'; // ATUALIZADO: Import do DAO
import 'package:music_app/data/services/audio_scanner.dart';
import 'package:music_app/core/theme.dart';

class TestDatabasePage extends StatelessWidget {
  const TestDatabasePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: APlayColors.background,
      appBar: AppBar(
        title: const Text("Diagnóstico de Banco", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: APlayColors.background,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Ícone de status visual
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bug_report_rounded, size: 80, color: Colors.orange),
              ),
              const SizedBox(height: 30),
              const Text(
                "Manutenção do Sistema",
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Utilize estas ferramentas para corrigir erros de indexação ou limpar o histórico de reprodução.",
                textAlign: TextAlign.center,
                style: TextStyle(color: APlayColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 40),
              
              // BOTÃO 1: EXCLUIR DADOS (Centralizado no MusicDao)
              _buildActionButton(
                context,
                icon: Icons.delete_forever_rounded,
                label: "Excluir Biblioteca e Logs",
                color: Colors.redAccent,
                onPressed: () async {
                  final confirmar = await _mostrarConfirmacao(context);
                  if (confirmar == true) {
                    await MusicDao.instance.limparBiblioteca();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Banco de dados limpo com sucesso!"),
                          backgroundColor: Colors.redAccent,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                },
              ),
              
              const SizedBox(height: 20),
              
              // BOTÃO 2: RESCAN (Dispara o serviço de scanner)
              _buildActionButton(
                context,
                icon: Icons.sync_rounded,
                label: "Realizar Rescan Total",
                color: Colors.blueAccent,
                onPressed: () async {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Iniciando escaneamento... aguarde.")),
                  );
                  await AudioScanner().scanMusicas();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Escaneamento concluído!"),
                        backgroundColor: Colors.blueAccent,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              
              const SizedBox(height: 40),
              const Text(
                "Dica: Se encontrar músicas com duração 0:00 ou duplicadas, utilize a opção 'Excluir' seguida de 'Rescan'.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white24, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget auxiliar para botões de ação consistentes
  Widget _buildActionButton(BuildContext context, {
    required IconData icon, 
    required String label, 
    required Color color, 
    required VoidCallback onPressed
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.15),
          foregroundColor: color,
          side: BorderSide(color: color.withValues(alpha: 0.3)),
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 0,
        ),
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        onPressed: onPressed,
      ),
    );
  }

  // Diálogo de segurança para operações destrutivas
  Future<bool?> _mostrarConfirmacao(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: APlayColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Tem a certeza?", style: TextStyle(color: Colors.white)),
        content: const Text(
          "Esta operação irá apagar todas as músicas indexadas e o seu histórico de audição. As suas playlists e favoritos serão preservados.",
          style: TextStyle(color: APlayColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar", style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Limpar Tudo", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}