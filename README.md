# Multipneus Simulator · 0.2.0

Uma manhã numa oficina do Ribatejo. Atende três clientes, apresenta orçamentos, troca os pneus traseiros e fecha as contas. O jogo é em português de Portugal e funciona offline.

![Menu e Ribatejo Compact](docs/screenshots/0.2/menu.png)

## Jogar no telemóvel

1. Descarrega [Multipneus-Simulator-0.2.apk](https://github.com/didi2003pt-pixel/multipneus-game/releases/download/v0.2.0/Multipneus-Simulator-0.2.apk) no Android 7 ou superior, com processador ARM de 32 ou 64 bits e OpenGL ES 3.
2. Abre o APK, permite a instalação a partir dessa origem se o Android o pedir e toca em **Instalar**.
3. Abre **Multipneus Simulator**, roda o telemóvel na horizontal e toca em **Novo jogo**.

Arrasta à esquerda para andar e à direita para olhar. Também podes tocar no marcador ou no botão laranja para caminhar até ao objetivo. Ao chegar, toca novamente para interagir. Durante o serviço, toca no número da ordem para consultar a lista de tarefas.

- Toca nos parafusos um a um ou mantém o botão premido para cada parafuso. Usa o pedal da desmontadora para tirar e montar o pneu.
- Na equilibradora toca quando o indicador passar na zona laranja, primeiro para o peso interior e depois para o exterior. Confirma a leitura a zero.
- O jogo guarda automaticamente o progresso após cada operação. Podes guardar na pausa. Uma operação interrompida recomeça no último passo concluído.

## Windows e desenvolvimento

O [ZIP da versão 0.2](https://github.com/didi2003pt-pixel/multipneus-game/releases/download/v0.2.0/Multipneus-Simulator-0.2.zip) inclui o projeto e a versão Windows x86-64. Extrai a pasta e executa `build/windows/Multipneus-Simulator.exe`. No PC usa WASD, rato, Shift, E, Tab para a ordem, Esc para pausa e F3 para os FPS.

Para desenvolver, usa Git LFS, importa `project.godot` no Godot 4.7.2 e carrega em F5. Para ensaiar uma roda isolada, abre `scenes/prototypes/feel_tire_change.tscn` e carrega em F6.

```bash
godot --headless --import
godot --headless -s tests/run_tests.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 30 -s tests/play_day.gd
```

O último comando usa um perfil temporário em Linux. A instalação de desenvolvimento requer os ficheiros reais do Git LFS, incluindo a imagem de arranque. Os testes e a matriz de dispositivos estão em [QA](docs/02_QA.md).

## Distribuição

O GitHub Actions valida cada alteração. A criação de uma etiqueta `v*` gera a versão Android e o ZIP com o projeto e Windows. Sem os segredos de assinatura indicados no [guia técnico](docs/01_GDD_TECNICO.md), a compilação usa uma chave temporária. Uma versão assinada com uma chave diferente requer desinstalação da anterior, com perda dos dados locais.

[Notas da versão](CHANGELOG.md) · [Decisões](docs/DECISIONS.md) · [Créditos de áudio](assets/audio/CREDITS.md) · [Licença da família Barlow](assets/ui/BarlowLicense.txt)

