# Regras para escrita de código

- Para funções ou classes que precisem de muitos parâmetros, prefira uma classe de dados simples para agrupar esses parâmetros e validar entradas quando isso melhorar clareza, coesão ou segurança. Em GDScript, use uma classe tipada que estende `Resource` (quando os valores são editados no editor ou salvos em arquivo) ou `RefCounted`. Se o projeto já tiver outro padrão equivalente, siga o padrão existente.
- Para consertar bugs ou melhorar a estrutura do código, priorize reescrever trechos antigos e ineficientes quando houver evidência clara de ganho de corretude, legibilidade, desempenho ou manutenção.
- Caso precise criar novas funções para substituir funções antigas, remova as funções legadas apenas depois de verificar que não há usos relevantes restantes ou que todos os usos foram migrados.
- Priorize arquivos diretos e bem definidos, com alta coesão e baixo acoplamento. Como regra geral, mantenha uma classe principal por arquivo, permitindo classes de dados ou classes auxiliares pequenas quando forem usadas apenas naquele contexto.
- Caso uma classe auxiliar passe a ter responsabilidade própria ou uso em mais de um contexto, mova-a para um arquivo isolado com nome e responsabilidade claros.

# Regras para a revisão

- Depois de toda implementação, antes da entrega, deve ser feita uma revisão.
- A revisão deve passar pelos pontos-chave do código implementado e verificar:
  - riscos de segurança;
  - acessos indevidos a dados, funções, rotas ou arquivos;
  - erros silenciosos ou falhas sem tratamento adequado;
  - impacto em comportamentos existentes;
  - corretude das funções alteradas.
- Quando aplicável, executar verificação de compilação, lint, typecheck, testes automatizados ou outro comando equivalente do projeto.
- Na entrega, informar quais validações foram executadas, quais resultados foram observados e o que não foi possível validar.

# Regras para a entrega

- Só entregue depois de revisar a implementação.
- Para entregas de implementação relevantes, gere um arquivo `.html` explicando o que foi feito. O HTML deve ser interativo, estético e fácil de ler.
- Todos os relatórios de entrega, revisão, auditoria ou validação devem ser criados dentro da pasta `reports/`.
- Não crie relatórios na raiz do projeto. A pasta `reports/` deve ser ignorada pelo Git para evitar versionar artefatos locais de entrega.
- Se a tarefa for apenas uma pergunta, análise rápida, revisão sem alterações ou comando simples, responda diretamente e informe que nenhum HTML foi gerado por não haver entrega de implementação.
- O HTML de entrega deve seguir este padrão:

### Primeiro Slide

- Deve mostrar uma tabela completa com arquivos criados ou alterados e um breve resumo.
- Deve mostrar abaixo o resultado das validações feitas.

### Slide-N

- Deve ser feito um slide para cada arquivo criado ou alterado.
- Nesse slide, mostrar nome, classes, funções e métodos relevantes.
- Para cada função ou classe relevante, apresentar protótipo, breve descrição e onde é usada.

### Último slide

- Visão geral
- Instruções de como executar testes ou como usar a mudança.
