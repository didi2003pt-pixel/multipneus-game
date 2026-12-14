# Som de Multipneus Simulator 0.3

Todos os sons são originais e sintetizados no arranque por `src/audio/sound.gd`.
Usam o mesmo regime de direitos do código do projeto. Não há ficheiros de áudio de terceiros.
Os identificadores abaixo correspondem aos sons reproduzidos no jogo.

| Barramento | Sons | Origem |
| --- | --- | --- |
| Ambient | room, compressor | Ruído filtrado, ventoinha de 100 Hz e motor alternativo com descarga de ar |
| SFX | step, door | Impactos amortecidos, fricção e dobradiça sintetizada |
| SFX | impact, air | Sequência de percussão pneumática e ruído de ar |
| SFX | changer, balancer | Rotações variáveis, harmónicos do motor e atrito modulado |
| SFX | hydraulic, rollers | Bomba sob carga, descarga da válvula e rodízios no piso |
| SFX | rubber, tester | Atrito do remendo e sinal do equipamento de diagnóstico |
| SFX | clunk, weight | Ressonâncias de metal e impacto de curta duração |
| SFX | click, error, confirm, payment | Cliques e notas sintetizadas com decaimento exponencial |

O volume geral atua no barramento Master. O volume de efeitos atua no barramento SFX.
