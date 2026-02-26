🎵 A-Play Music

A-Play é um reprodutor de música local premium construído com Flutter. Foi desenvolvido para oferecer uma experiência de ponta aos usuários que mantêm suas bibliotecas de música no dispositivo (offline), combinando um design moderno com funcionalidades de telemetria e estatísticas geralmente encontradas apenas em plataformas de streaming como o Spotify.

✨ Principais Funcionalidades

🎧 Reprodução em Segundo Plano: Motor de áudio robusto com controles nativos na tela de bloqueio e na barra de notificações do Android.

📊 Estatísticas Reais (Regra dos 70%): O A-Play possui um motor de telemetria inteligente à prova de falhas. Uma música só é registrada no seu histórico de reprodução se for ouvida durante, pelo menos, 70% do seu tempo total. Pular a música pela barra de progresso não engana o sistema!

🧾 Recibos Mensais: Transforme seus hábitos musicais em uma experiência visual. O aplicativo gera um "Recibo" das faixas mais ouvidas de cada mês, que pode ser exportado como imagem para a galeria.

🕰️ Máquina do Tempo & Wrapped: Acompanhe gráficos mensais das suas reproduções e acesse uma Retrospectiva Anual (Wrapped) detalhada diretamente a partir do seu histórico offline.

🎨 UI Reativa e Dinâmica: A interface principal do player extrai ativamente as cores predominantes da capa do álbum atual, gerando fundos animados e envolventes.

🗂️ Gerenciamento Inteligente de Biblioteca:

Varredura ultrarrápida em background utilizando o banco de dados SQLite em lote (Batch).

Criação de Playlists personalizadas (com suporte para escolher capas diretamente da galeria de fotos).

Sistema de "Músicas Curtidas" (Favoritos) a um toque de distância.

🎤 Perfis de Artistas: Organização automática das faixas por artistas com integração inteligente.


🛠️ Tecnologias e Pacotes Utilizados

O aplicativo foi desenvolvido utilizando o framework Flutter e a linguagem Dart. As bibliotecas vitais que tornam este projeto possível incluem:

just_audio & audio_service: Para o gerenciamento do motor de áudio e reprodução nativa em segundo plano.

sqflite: Banco de dados local ultrarrápido para gerenciar milhares de arquivos, playlists e milhões de linhas de histórico de telemetria.

on_audio_query_pluse: Para a leitura e indexação eficiente dos arquivos .mp3 e .flac do armazenamento externo do dispositivo.

palette_generator_master: Algoritmo de extração de cores das artes dos álbuns.

Outros utilitários: photo_manager, permission_handler, intl, flutter_launcher_icons.

🚀 Como Executar o Projeto

Pré-requisitos:

Flutter SDK instalado no seu computador.

Um dispositivo Android físico (recomendado para testar as permissões de arquivos e a reprodução de áudio em background) ou um Emulador Android bem configurado.

Passos:

Clone o repositório:

git clone [https://github.com/SeuUsuario/a-play-music.git](https://github.com/SeuUsuario/a-play-music.git)


Entre na pasta do projeto:

cd a-play-music


Instale as dependências do Flutter:

flutter pub get


(Opcional) Gere os ícones do sistema se fez alguma alteração na logo:

flutter pub run flutter_launcher_icons


Execute o aplicativo:

flutter run


Nota: No primeiro acesso, certifique-se de aceitar todas as permissões de arquivos (Armazenamento) e notificações do Android para garantir o funcionamento correto do scanner de músicas e do player.

👨‍💻 Autor

Desenvolvido com 🩵 por Allan.
