# Análise da base de partida

A árvore de main em 4ec92320a0a39a99be07ba4a0f5f8f49570baf4b está vazia. O histórico local contém uma aplicação Web anterior removida, sem project.godot. Não existem cenas, contratos da Fundação 0.1, catálogo, regras de continuidade nem testes de referência para executar ou migrar.

A versão 0.2 partirá da especificação funcional. O alvo prioritário é Android em paisagem, com Godot 4.7.2 e renderização Compatibility. A área jogável limita-se à oficina e à sua entrada.

    Entrada tátil ou teclado → cena principal → domínio RefCounted → JSON
                                        ↓
                                 oficina 3D e HUD

1. Validar o ciclo de uma roda e a exportação para Android (risco elevado, sobretudo os templates e a assinatura).
2. Construir catálogo, encomendas, inventário, contabilidade e persistência com testes (complexidade média).
3. Integrar deslocação, máquinas, três clientes e fecho do dia (complexidade elevada).
4. Ajustar ergonomia tátil, luz, materiais, som, gravação e retoma (complexidade elevada). Verificar no motor e distinguir dos ensaios em aparelho físico.
