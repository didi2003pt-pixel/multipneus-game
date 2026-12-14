# Multipneus Simulator · Coruche 0.3.0

[**Descarregar o APK para Android**](https://github.com/didi2003pt-pixel/multipneus-game/releases/download/v0.3.0/Multipneus-Simulator-0.3.apk) · [Windows e projeto Godot](https://github.com/didi2003pt-pixel/multipneus-game/releases/download/v0.3.0/Multipneus-Simulator-0.3.zip) · [Galeria](docs/screenshots/0.3/)

São 08h30 na Azervadinha. Um SUV puxa para a direita e há um trator com o pneu rasgado que tem de voltar à seara amanhã. Escolhe quem atendes primeiro. Tens seis marcações, duas zonas de trabalho e uma oficina para gerir em português de Portugal. Podes jogar offline.

![Agenda da oficina com seis veículos e respetivos serviços](docs/screenshots/0.3/agenda.png)

## Primeira partida no telemóvel

1. Descarrega o APK num aparelho Android 7 ou superior com processador ARM de 32 ou 64 bits e OpenGL ES 3. Abre o ficheiro e confirma a instalação.
2. Abre **Multipneus Coruche** na horizontal. Toca em **Novo jogo** e escolhe uma marcação. **Turno clássico** recupera a manhã de três clientes da versão 0.2.
3. Atende o cliente do lado de dentro do balcão. Lê o pedido, prepara o orçamento e confirma o preço. Alguns clientes apresentam o cartão CAI. Os descontos de 30% nos pneus e 25% nos serviços já estão refletidos na proposta.
4. Arrasta à esquerda para andar e à direita para olhar. Também podes tocar no botão laranja para caminhar até ao objetivo. Ao chegar, toca novamente para interagir. Toca no número da ordem para consultar os passos em falta.
5. Regressa ao balcão para cobrar. O recibo permite voltar à agenda até fechares o dia.

O Android permite manter a 0.2 e a 0.3 instaladas em simultâneo. Cada uma tem a sua gravação. Dentro da 0.3 os dois turnos partilham um espaço de gravação. O jogo pede confirmação antes de substituir o progresso. Podes retomar a partir da última operação concluída.

## Serviços

| Veículo | O que podes fazer |
| --- | --- |
| Ribatejo Compact | Escolhe os dois pneus traseiros, trabalha na desmontadora e acerta os pesos na equilibradora. |
| Lezíria SUV | Monta os quatro alvos, roda o volante e ajusta a convergência de cada roda dianteira. Compara as medições no relatório. |
| Montado 4×4 | Localiza a fuga pelas bolhas. Arrasta para retirar o prego, aplicar o remendo e passar o rolo. Testa a reparação e equilibra a roda. |
| Sorraia Carga | Trabalha na dianteira direita do camião com o carro elevatório, o mandril e o disco hidráulico. |
| Várzea 165 | Troca o pneu traseiro do trator. Acerta a pressão no mostrador, centra a jante e aperta as porcas em cruz. |
| Ribatejo Compact | Prepara a inspeção focando os dois médios. Arrasta cada feixe até à cruz no regloscópio. |

Os modelos, personagens, preços e matrículas são fictícios. As medições, pressões e operações são simplificações para o jogo. Para uma intervenção real, consulta um profissional.

| Alinhamento | Pesados e agrícolas |
| --- | --- |
| ![Ajuste da convergência](docs/screenshots/0.3/alinhamento.png) | ![Desmontadora hidráulica](docs/screenshots/0.3/hidraulica.png) |
| ![Volante da consola](docs/screenshots/0.3/volante.png) | ![Camião na segunda box](docs/screenshots/0.3/camiao.png) |

## Windows e desenvolvimento

Extrai o ZIP e executa `build/windows/Multipneus-Simulator.exe`. No PC usa WASD, rato, Shift para correr, E para interagir, Tab para a ordem, Esc para pausa e F3 para os FPS. Na consola usa as setas para ajustar, Tab para mudar de roda e E para confirmar.

Para desenvolver, usa Git LFS, importa `project.godot` no Godot 4.7.2 e carrega em F5. Para ensaiar uma roda isolada, abre `scenes/prototypes/feel_tire_change.tscn` e carrega em F6. Os comandos seguintes usam perfis de teste temporários em Linux.

```bash
git lfs pull
godot --headless --import
godot --headless -s tests/run_tests.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 30 -s tests/play_day.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 30 -s tests/play_shift.gd
```

As miniaturas da agenda são renderizadas com os modelos do jogo. Para as recriar com um ecrã gráfico disponível, executa `godot --audio-driver Dummy -s tools/render_fleet.gd` e volta a importar o projeto.

## Distribuição

O GitHub Actions valida as alterações. A criação de uma etiqueta `v*` gera o APK e o ZIP com o projeto e a versão Windows x86-64. Sem os segredos de assinatura indicados no [guia técnico](docs/01_GDD_TECNICO.md), a compilação usa uma chave temporária. Duas compilações do mesmo pacote com assinaturas diferentes exigem reinstalação, com perda dos dados locais.

[Notas da versão](CHANGELOG.md) · [Testes](docs/02_QA.md) · [Decisões](docs/DECISIONS.md) · [Áudio](assets/audio/CREDITS.md) · [Licença da família Barlow](assets/ui/BarlowLicense.txt)
