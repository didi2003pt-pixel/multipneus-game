# Ciclo de uma roda

Para experimentar apenas as ferramentas, abrir `scenes/prototypes/feel_tire_change.tscn` e premir F6. A cena repete as cinco operações da oficina sem alterar o inventário ou o jogo guardado. A seta no canto superior esquerdo termina o ensaio. Na oficina, a mesma seta cancela a operação atual.

1. **Retirar a roda.** Tocar nos cinco parafusos, um de cada vez. Em alternativa, manter o botão de ação ou a tecla E durante 0,79 s por parafuso. A chave vibra, o parafuso roda e cada posição concluída ganha um visto. Manter a ação para retirar a roda.
2. **Desmontar.** Fixar a roda, tocar no pedal e retirar o pneu usado. O prato dá duas voltas em 3,2 s. A jante fica na máquina.
3. **Montar.** Posicionar o pneu novo, acionar o pedal e encher. A banda de rodagem é mais funda. A oficina só consome o pneu no fim da operação.
4. **Equilibrar.** Iniciar a leitura de 2,85 s e aplicar os pesos quando o marcador cruza o arco laranja. A face interior pede 15 g e a exterior pede 10 g. A margem angular de 0,32 rad para cada lado dá janelas de cerca de 0,44 s e 0,36 s. Um erro mantém o peso por aplicar e bloqueia novas tentativas por 0,76 s. Repetir a leitura para confirmar 0 g nas duas faces.
5. **Reinstalar.** Encaixar a roda no cubo e apertar os cinco parafusos. O botão de ação sugere uma sequência em cruz. Também é possível escolher cada parafuso diretamente.

## Validação

Em Godot 4.7.2 no Linux, um ensaio com eventos de rato percorreu as cinco operações e produziu cinco conclusões. Validei também erros de posicionamento, recuperação e leitura final. Com eventos táteis simulados e teclado sob Xvfb, verifiquei toque direto, pressão contínua, interrupção de uma pressão, tecla E e cancelamento. Inspecionei as cinco operações em 1280 × 720 e o indicador de equilibragem em 900 × 800.

Em passos de 16 ms, com comandos imediatos e acerto à primeira passagem, as ferramentas somaram 33,86 s de simulação. O alvo de 60 a 120 s por roda inclui leitura das instruções, deslocações e alinhamento na oficina. O tempo de uma pessoa a jogar e a ergonomia num telemóvel físico ficam por medir.
