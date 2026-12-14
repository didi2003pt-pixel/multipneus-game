# Continuidade

Manter a API de comandos em `src/domain/game.gd`. Validar o SKU e os custos em cêntimos no domínio. O inventário e o diário financeiro só recebem operações de negócio, nunca cliques diretos da interface. Ao acrescentar um passo, testar cancelamento, repetição e recuperação entre passos.

As gravações 0.2 e 0.3 usam o esquema 1. Na ausência da propriedade opcional `extended`, o jogo recupera o turno clássico. Para alterar a estrutura, acrescentar uma migração, conservar um exemplo do esquema anterior e repetir a retoma da ordem e do pagamento. Os três testes do README devem passar antes da exportação. Para atualizar uma instalação Android, conservar a assinatura e aumentar o código de versão.
