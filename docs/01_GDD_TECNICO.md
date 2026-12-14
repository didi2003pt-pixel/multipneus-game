# A manhã de trabalho

A receção inicia cada pedido. O carro encontra-se no elevador, na única box. O jogador escolhe a proposta e faz as operações no eixo traseiro. A primeira cliente apresenta a sequência, o segundo tem um limite de 135 € e a terceira pede uma referência esgotada. O dia termina após três decisões de serviço.

## Integração

- `scenes/main/main.tscn` carrega o cenário e `src/application/main.gd` coordena comandos, câmara, pausa, estado e gravação. `bay.gd` traduz os estados em pneus, jantes, personagens e alvos. O movimento assistido usa A* sobre o espaço livre medido pela cápsula de colisão.
- `src/domain/game.gd` é o ponto de entrada do domínio. `talk()`, `propose(sku)`, `decide(choice)`, `advance(wheel, expected_step)`, `pay()` e `next_client()` devolvem dicionários com `ok`, `error_code` e `message`. Os dados do catálogo estão em `data/catalog.json`.
- Uma ordem só admite uma roda desmontada de cada vez. Os índices 0 e 1 correspondem às traseiras esquerda e direita. O passo passa por montada, retirada, sem pneu, pneu montado, equilibrada e reinstalada. `src/service/operation.gd` emite conclusão ou cancelamento. O domínio só avança com a conclusão.
- `inventory.gd` gere `reserve(order_id, sku, qty)`, `consume(order_id, sku, qty)`, `release(order_id)` e `receive(sku, qty, unit_cost_cents)`. A disponibilidade é o stock físico menos a reserva. A aceitação reserva o par e a montagem consome uma unidade.
- `economy.gd` regista movimentos em cêntimos com chaves únicas. Os pneus em consignação são debitados à montagem. A entrega especial é paga na encomenda. `work_order.gd` confere as duas referências, o consumo, a equilibragem e a reinstalação antes de autorizar o pagamento.
- `save_system.gd` valida a versão e o checksum do JSON. Usa `user://save.tmp`, `user://save.json` e `user://save.bak`. `extra` guarda posição e ângulos. Posição dos clientes e peças deriva do estado estável da ordem. A pausa e os ecrãs temporários são reconstruídos. As preferências ficam em `user://settings.cfg`.

## Exportação

Godot 4.7.2, renderizador Compatibility, pacote `pt.multipneus.simulator`, código de versão 2, mínimo API 24. O APK inclui ARM de 32 e 64 bits. O fluxo `.github/workflows/release.yml` usa Java 21 e Android Build Tools 36.0.0. Para conservar a identidade de assinatura entre versões, configurar no GitHub Actions os segredos `ANDROID_KEYSTORE_BASE64` (PKCS12), `ANDROID_KEY_ALIAS` e `ANDROID_KEY_PASSWORD`. O fluxo gera uma chave descartável se faltar o primeiro. A compilação local e a execução de CI podem por isso ter assinaturas diferentes.
