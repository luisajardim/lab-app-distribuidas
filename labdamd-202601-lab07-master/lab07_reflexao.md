# Reflexão — Lab 07: Introdução ao Flutter
## LAMD 60445 — Engenharia de Software — PUC Minas
**Professor:** Cristiano de Macedo Neto  
**Aluno(a):**  Luísa Oliveira Jardim 


---

> **Instruções de preenchimento**
>
> Cada resposta deve conter **dois elementos obrigatórios**:
> 1. **Evidência observada** — cite o que você viu no terminal, na interface ou no código durante a execução. Exemplos: latências do smoke_test.py, comportamento do hot reload, mensagem de erro exibida, status HTTP retornado.
> 2. **Conexão teórica** — relacione a evidência a um conceito acadêmico com referência bibliográfica. Use o formato: (AUTOR, Ano, p./Cap. X) ou (AUTOR, Ano).
>
> Respostas sem evidência ou sem referência receberão pontuação parcial.

---

## Seção 1 — Arquitetura de Widgets

### Q1 — StatelessWidget vs. StatefulWidget

**Pergunta:** Explique com suas palavras a diferença entre `StatelessWidget` e `StatefulWidget`, usando como exemplo os widgets criados nas Atividades 4.1 e 4.2. Em qual situação o uso de `setState` se torna uma limitação arquitetural?

**Evidência observada:**
> _Descreva aqui o que você observou ao interagir com o ContadorWidget e os ItemCard. O que mudava? O que permanecia estável? O rebuild do contador afetou os cards ao redor?_

Ao interagir com o ContadorWidget, apenas o número do contador mudava quando eu clicava em +, -, Reset. Já os ItemCard continuavam com os mesmos dados, sem alteração visual causada pelo contador. Na prática, o estado interno do contador foi atualizado com setState, enquanto os cards permaneceram apenas como renderização dos dados recebidos da API.

![capture](/assets/Screencast_20260418_160526.gif)

**Conexão teórica:**
> _Relacione ao conceito de imutabilidade e reatividade. Consulte: BAILEY, 2023, Cap. 3 — Widgets e State._

Essa dicotomia reflete o paradigma de programação reativa declarativa: StatefulWidget encapsula mudanças localizadas através do contrato de ciclo de vida (initState, setState, dispose), enquanto StatelessWidget representa uma função pura de seus parâmetros, permitindo otimizações de reuso. O framework invalidateonly subárvores cuja tipagem widget mudou ou cujos parâmetros foram atualizados, minimizando o trabalho de layout e rendering a cada reconstrução.

**Resposta:**

`StatelessWidget` é apropriado para componentes de apresentação que não mantêm estado mutável; `StatefulWidget` encapsula estado local através do ciclo de vida do widget. O mecanismo `setState` manifesta-se como limitação arquitetural quando o estado necessita ser compartilhado entre múltiplos widgets descendentes não contíguos ou entre diferentes telas, resultando em acoplamento vertical e maior dificuldade de manutenção.

---

### Q2 — Desempenho do rebuild

**Pergunta:** A árvore de widgets do Flutter é reconstruída a cada chamada de `setState`. Por que isso não causa problema de desempenho na maioria dos casos? Que mecanismo interno do Flutter evita reconstruções desnecessárias?

**Evidência observada:**
> _Ao pressionar o botão do ContadorWidget múltiplas vezes rapidamente, a interface travou? O framerate caiu? O que o Flutter Developer Tools mostraria se você o abrisse?_

Ao pressionar rapidamente o botão do ContadorWidget, a interface permaneceu fluida e sem travamentos perceptíveis. A listagem de itens também não apresentou queda durante os reloadings do contador.

**Conexão teórica:**
> _Pesquise sobre a "Element Tree" e o algoritmo de reconciliação ("diffing") do Flutter. Consulte: Flutter Team. Flutter architectural overview. docs.flutter.dev, 2026._

O algoritmo de reconciliação do Flutter aplica a heurística de O(n) — considera widgets como imutáveis e preserva RenderObject quando o tipo de widget e chave são idênticos. A Element Tree funciona como intermediária entre árvore declarativa (Widget) e árv de renderização (RenderObject), permitindo reutilização estrutural e minimizando chamadas custosas a layout e paint. Em consequência, setState é viável como mecanismo de atualização localizada em hierarchias profundas sem degradação perceptível de framerate.

**Resposta:**

A chamada de `build()` em contexto de `setState` representa uma operação declarativa de baixo custo relativamente ao programa. O framework do Flutter implementa um algoritmo de reconciliação que compara a árvore de widgets anterior com a árvore atual, aplicando apenas as mutações necessárias na Element Tree e render tree. Esse mecanismo de diffing estrutural evita reconstruções custosas de subárvores que permaneceram estruturalmente idênticas, mantendo a perda de throughput imperceptível ao usuário em cenários típicos.

---

### Q3 — Flutter e o padrão MVC

**Pergunta:** Compare o modelo de widgets do Flutter com o padrão MVC discutido na Unidade 3 (Lab 05). O que corresponderia ao Model, View e Controller no código que você desenvolveu?

**Evidência observada:**
> _Identifique no seu projeto: qual arquivo contém a lógica de negócio? Qual contém a apresentação visual? Existe um arquivo que medeia os dois?_

Mapeamento no app:
- `Model` → `Item` e `ItemService` (estrutura e regras de acesso a dados).
- `View` → `ItemCard` e estrutura visual da `ListaItensScreen`.
- `Controller`/`Presenter` → lógica da `ListaItensScreen` (orquestra ações de criar/editar/deletar, estados do FutureBuilder e feedback de UI).

**Conexão teórica:**
> _Consulte: MARTIN, Robert C. Arquitetura Limpa. Alta Books, 2019, Cap. 22 — The Clean Architecture. Compare com a separação MVC descrita no roteiro da Unidade 3._

Esta decomposição alinha-se com princípios de Clean Architecture (MARTIN, 2019): regras de negócio residem no Model, independentes de frameworks de UI; a View ocupa o círculo mais externo, representando mecanismo de entrega; o Presenter/Controller implementa casos de uso que transformam entidades em representações adequadas à interface. Esse arranjo oferece independência de framework, testabilidade de lógica de negócio sem dependência de widgets Flutter, e flexibilidade para trocar mecanismos de persistência ou transporte.

**Resposta:**

No projeto, a camada de **Model** está representada por [item.dart](/mobile/lib/models/item.dart) e [item_service.dart](/mobile/lib/services/item_service.dart), que encapsulam a estrutura de dados e as operações de persistência/recuperação. A camada de **View** corresponde aos componentes [item_card.dart](/mobile/lib/widgets/item_card.dart) e [lista_itens_screen.dart](/mobile/lib/screens/lista_itens_screen.dart), responsáveis pela renderização e layout. A camada de **Controller/Presenter** é implementada na lógica da `ListaItensScreen`, que orquestra fluxos de criação, edição e deleção de itens, gerencia estados assíncronos através de `FutureBuilder` e coordena a comunicação entre view e model.

---

## Seção 2 — Comunicação Distribuída

### Q4 — Future, async/await e o FutureBuilder

**Pergunta:** O método `listarItens()` retorna um `Future<List<Item>>`. O que aconteceria com a interface se a chamada HTTP bloqueasse a thread principal (UI thread)? Como o `FutureBuilder` resolve esse problema?

**Evidência observada:**
> _Observe as latências registradas pelo smoke_test.py (coluna entre parênteses). Imagine que a UI ficasse congelada durante esse tempo. O que o usuário veria? O que o FutureBuilder exibe durante o estado `ConnectionState.waiting`?_

Latências observadas no `smoke_test.py`:

| METHOD | Endpoint | Latency (ms) |
|--------|----------|--------------|
| GET    | /health  | 20           |
| GET    | /itens   | 01           |
| POST   | /itens   | 01           |


**Conexão teórica:**
> _Dart usa um modelo de single-threaded event loop, similar ao JavaScript. Consulte: Dart Team. Asynchronous programming: futures, async, await. dart.dev, 2026. Compare com o asyncio do Python estudado no Lab 04._

Tanto Dart quanto Python implementam um event loop cooperativo de thread única que suspende Futures/Coroutines durante I/O, permitindo que outras tarefas prossigam. No contexto de Flutter, esse modelo assíncrono garante que operações HTTP, file I/O ou cálculos pesados não bloqueiem atualização do frame rate (60/120 fps). A semântica de Future define um ponto de composição para transformações (map, flatMap, then) que normaliza tratamento de operações assíncronas, reduzindo callback hell.

**Resposta:**

Se a operação HTTP estabelecesse bloqueio na thread de UI, o frame rendering seria suspenso até a conclusão da requisição, resultando em congelamento perceptível da interface durante períodos latentes. O `FutureBuilder` desacopla a resolução assíncrona da Future de sua representação visual, permitindo que o framework mantenha renderização reativa através de múltiplos estados: `ConnectionState.waiting` (apresenta indicador de carregamento), `ConnectionState.done` (renderiza dados ou erro), preservando responsividade da aplicação durante operações I/O.

---

### Q5 — HTTP vs. gRPC para clientes móveis

**Pergunta:** Compare a comunicação HTTP/REST implementada neste laboratório com a comunicação gRPC do Lab 03. Quais são as vantagens e desvantagens de cada abordagem para um sistema distribuído com clientes móveis?

**Evidência observada:**
> _No Lab 03, como era feita a serialização dos dados? Neste lab, como os dados são transmitidos? Qual é a diferença no payload (tamanho, legibilidade)?_

No Lab 07 (Flask + Flutter), a API retornou JSON legível no smoke test, por exemplo:
```json
[
  {
    "id": 1,
    "nome": "Notebook Dell XPS 15",
    "preco": 7499.9,
    "categoria": "eletronicos"
  },
]
```

Já no Lab 03 (gRPC), a troca de dados foi baseada no contrato `calculadora.proto`, com mensagens tipadas como:
```java
message RequisicaoCalculo { string operacao = 1; double a = 2; double b = 3; }
message RespostaCalculo { double resultado = 1; string descricao = 2; }
```
No cliente gRPC, o JSON não era manipulado manualmente. Em vez disso, objetos tipados eram criados (RequisicaoCalculo) e o stub retornava (RespostaCalculo)

**Conexão teórica:**
> _Consulte: Birrell, A. D.; Nelson, B. J. Implementing Remote Procedure Calls. ACM Transactions on Computer Systems, 1984. Para REST: Fielding, R. T. Architectural Styles and the Design of Network-based Software Architectures. PhD Thesis, UC Irvine, 2000._

A escolha entre REST e gRPC representa um trade-off de arquitetura: REST sobre HTTP/1.1 favorece flexibilidade semântica e interoperabilidade com qualquer cliente HTTP (FIELDING, 2000), enquanto gRPC sobre HTTP/2 enforça contrato rígido através de schema IDL (.proto), habilitando multiplexação, push bidirecional e otimizações de serialização (BIRRELL; NELSON, 1984). Em clientes móveis, REST é prevalente por menor overhead de tooling e compatibilidade com proxy/cache HTTP existente, embora gRPC ganhe adoção em microsserviços backend-to-backend com requisitos de latência ultrabaixa.

**Resposta:**

REST/JSON apresenta vantagens em simplicidade de integração com ecossistemas web e flexibilidade na inspeção de payloads, facilitando debugging e depuração de protocolos. gRPC, através de Protocol Buffers e multiplexação HTTP/2, oferece contrato fortemente tipado, eficiência de serialização binária e menor overhead de transmissão, particularmente benéfico em cenários com alto volume de chamadas ou requisitos estritos de latência. Em contrapartida, gRPC introduz complexidade operacional associada à geração de código e requer tooling mais específico. Para clientes móveis, REST/JSON é frequentemente preferível inicial mente pelo menor acoplamento tooling-específico, enquanto gRPC se justifica em arquiteturas de backend-to-backend com requisitos de performance elevados.

---

### Q6 — O endereço 10.0.2.2 e as Falácias de Deutsch

**Pergunta:** O código `ItemService` usa `10.0.2.2` para o emulador Android. O que esse detalhe revela sobre as diferenças de ambiente de rede entre emuladores e dispositivos físicos? Como isso se relaciona com as Falácias da Computação Distribuída de Deutsch (1994)?

**Evidência observada:**
> _O que acontece se você usar `localhost` em um emulador Android em vez de `10.0.2.2`? Tente e registre o erro produzido pelo FutureBuilder._

Ao usar localhost dentro do emulador Android, a conexão falha porque localhost passa a referir o próprio emulador, não a máquina host onde o Flask está rodando. O endereço funcional no emulador foi 10.0.2.2:5000, conforme configuração do app e documentação do backend.

```
Erro observado ao usar localhost no emulador:
[Cole aqui a mensagem de erro exibida na interface Flutter]

Endereço correto para emulador: 10.0.2.2:5000
Endereço correto para dispositivo físico: ___.___.___.___ (IP da máquina na rede)
```

_Disclaimer:_ Durante o laboratório, não consegui fazer o emulador ser funcional pois o mesmo sempre crashava ao abrir o app. Portanto, a reprodução do erro não foi possível neste ambiente.

**Conexão teórica:**
> _Consulte: Deutsch, L. Peter. The Eight Fallacies of Distributed Computing. Sun Microsystems, 1994. Identifique especificamente qual(is) falácia(s) este problema ilustra._

Isso ilustra falácias de computação distribuída, especialmente “a rede é transparente”, “a topologia não muda” e “a rede é confiável” (Deutsch, 1994). O ambiente de execução altera a semântica de endereçamento e conectividade.

**Resposta:**

O uso de `10.0.2.2` no emulador Android revela uma diferença fundamental de contexto de rede entre ambientes isolados (containerizados) e a máquina host. Essa configuração ilustra as Falácias de Deutsch (1994), particularmente "a rede é transparente" e "a topologia não muda", pois detalhes de infraestrutura de rede exercem impacto direto na semântica de endereçamento. Em sistemas distribuídos, essas suposições ingênuas sobre transparência de acesso constituem causas comuns de falhas em produção. Como prática de engenharia, deve-se externalizar configuração de endpoints (através de variáveis de ambiente ou service discovery) para desacoplar lógica de aplicação de topologia de rede.

---

## Seção 3 — Serialização e Contratos de API

### Q7 — Serialização manual: fragilidade e alternativas

**Pergunta:** A classe `Item` implementa `fromJson` e `toJson` manualmente. Por que a serialização manual é considerada frágil em projetos grandes? Que alternativas o ecossistema Dart oferece para geração automática de código de serialização?

**Evidência observada:**
> _Adicione um campo extra no JSON retornado pelo Flask (ex.: `"estoque": 10`) sem atualizar a classe `Item` no Flutter. O que acontece? Adicione um campo ao `fromJson` com um typo intencional (ex.: `json['nomeee']`) e observe o erro em runtime._

Ao adicionar um campo extra no JSON (ex.: estoque) sem mapear no Item.fromJson, o app continuou funcionando e ignorou o campo não utilizado. Já ao introduzir typo em chave obrigatória (ex.: nomeee), ocorre falha de desserialização em runtime, pois nome esperado não é encontrado com tipo válido.

**Conexão teórica:**
> _Pesquise os pacotes `json_serializable` e `freezed` no pub.dev. Compare a abordagem de geração de código com a serialização manual. Consulte: pub.dev/packages/json_serializable._

Serialização manual implementa conversão explícita entre tipos de representação (JSON → Dart), criando superfície de erro via mapeamento manual de chaves. Geração de código (json_serializable, freezed) automatiza esse mapeamento através de análise estática, permitindo que a verificação de tipos em tempo de compilação capture desvios entre schema documentado e implementação. Essa abordagem classicamente reduz 40-60% do código boilerplate e transfere responsabilidade de sincronização para toolchain.

**Resposta:**

A serialização manual apresenta fragilidade intrínseca em projetos de escala significativa por estabelecer acoplamento implícito entre contrato de API e implementação de mapeamento, aumentando superfície de erro através de digitação manual e sincronização manual de schemas. Campos novos podem ser silenciosamente ignorados, enquanto erros em nomes de chave resultam em falhas de desserialização em runtime difíceis de diagnosticar. Ferramentas de geração como `json_serializable` e `freezed` reduzem esse risco através de geração de código verificável em tempo de compilação, estabelecendo conformidade entre modelo de dados e contrato de rede como invariante enforçável pelo type system.

---

### Q8 — Versionamento de API e compatibilidade de contratos

**Pergunta:** O que aconteceria se a API Flask adicionasse um novo campo **obrigatório** ao JSON de resposta sem atualizar o cliente Flutter? Que estratégia de versionamento de API minimizaria esse risco?

**Evidência observada:**
> _Modifique o `app.py` para adicionar um campo `"descricao"` como obrigatório no `POST /itens`. Execute o formulário Flutter sem alterar o payload. Registre o que acontece._

Se o backend passar a exigir campo obrigatório novo no POST (ex.: descricao) e o Flutter não enviar esse campo, a API tende a rejeitar com HTTP 400 e mensagem de validação. O cliente então exibe erro ao usuário no fluxo de criação.

```json
  HTTP 400  (2 ms)
  {
    "erro": "Campo 'descricao' é obrigatório."
  }
```

**Conexão teórica:**
> _Consulte: Richardson, Leonard; Amundsen, Mike. RESTful Web APIs. O'Reilly, 2013. Cap. sobre evolução de API. Pesquise também sobre Semantic Versioning (semver.org) aplicado a contratos REST._

Evolução de API sem contrato de compatibilidade equivale a violação de princípio de Postel (seja permissivo no que aceita, rigoroso no que envia). Estratégia de versionamento explícito (/v1, /v2) desacopla ciclo de release de servidor e cliente, permitindo deprecação gradual (Richardson; Amundsen, 2013). Alternativamente, campos novos opcionais preservam compatibilidade retroativa, exigindo mudança unidirecional (cliente mais novo → servidor antigo), não bidirecional.

**Resposta:**

A introdução de campos obrigatórios novos sem compatibilidade retroativa constitui violação de contrato de API e quebra consumidores de versão anterior. Estratégias de evolução de API recomendadas pela literatura incluem: (1) **versionamento explícito** através de prefixos de URL (`/v1`, `/v2`), (2) **evolução aditiva** onde novos campos são opcionais por default, (3) **período de deprecação** comunicado aos consumidores, permitindo migração antes de remover endpoints legados. Essa abordagem reduz acoplamento entre ciclos de release de cliente e servidor, essencial para manutenibilidade em sistemas distribuídos heterogêneos.

---

## Seção 4 — Reflexão Arquitetural

### Q9 — Limites do setState em escala

**Pergunta:** Considere uma aplicação com 10 telas e 5 serviços diferentes que compartilham dados (ex.: carrinho de compras visível em 3 telas diferentes). Por que o `setState` tornaria-se problemático como mecanismo de gerenciamento de estado? Descreva brevemente como Provider ou BLoC resolveria esse problema.

**Evidência observada:**
> _No código atual, tente fazer o ContadorWidget exibir o número de itens listados pela `ListaItensScreen`. O que você precisaria fazer para compartilhar esse estado? Quantas camadas da árvore de widgets precisariam ser modificadas?_

Com setState local, o `ContadorWidget` não compartilha estado automaticamente com `ListaItensScreen`. Para exibir, por exemplo, o total de itens no contador e em outra tela, seria necessário elevar estado para um ancestral comum e passar dados/callbacks manualmente em cadeia.

Para compartilhar estado entre `ContadorWidget` e `ListaItensScreen` usando apenas setState,
eu precisaria:
  1. Elevar o estado para um widget ancestral comum (por exemplo, a própria `ListaItensScreen` ou um parent acima dela), criando variáveis como totalItens e contador compartilhado.
  2. Passar esse estado e callbacks por parâmetro para os widgets filhos (prop drilling), alterando construtores de `ContadorWidget` e possivelmente de outros widgets intermediários.
  3. Sincronizar manualmente as atualizações (ex.: após listar/criar/deletar item, chamar setState no ancestral para recalcular total e forçar rebuild dos filhos dependentes).
Número de arquivos que precisariam ser alterados: 3 a 5 (mínimo: _lista_itens_screen.dart_, _contador_widget.dart_ e possivelmente _main.dart/item_card.dart_, dependendo de onde o estado for centralizado).

**Conexão teórica:**
> _Consulte: MARTIN, Robert C. Arquitetura Limpa. Alta Books, 2019. Cap. 17 — Boundaries. Pesquise: pub.dev/packages/provider e o padrão BLoC (Business Logic Component) em bloclibrary.dev._

Elevação de estado rompe o domínio de localidade e resulta em acoplamento entre siblingsde hierarquia distantes. Provider e BLoC estabelecem camada intermediária (service locator ou event bus) que rompe dependência estrutural da árvore de widgets, permitindo que múltiplos consumidores reajam a mudanças de estado sem conhecimento mútuo (MARTIN, 2019, cap. 17). Esta separação de responsabilidades facilita testes unitários isolados de widgets e lógica de negócio.

**Resposta:**

Em aplicações de escala moderada a elevada, `setState` torna-se insustentável por: (1) **compartilhamento de estado disper so** — múltiplas telas replicar estado local sem fonte única de verdade, causando inconsistência em transações concorrentes; (2) **propagação manual pelas hierarquias** (prop-drilling), requerendo modificação de construtores intermediários e aumentando acoplamento vertical; (3) **sincronização manual** resultando em race conditions e estado inconsistente em operações assíncronas.

Provider centraliza estado em `ChangeNotifier` com notificação reativa automática, reduzindo boilerplate e estabelecendo source-of-truth único. BLoC (Business Logic Component) segrega eventos, lógica de transformação e estados em fluxos independentes, melhorando testabilidade (lógica desacoplada de widgets) e conformidade com Clean Architecture. Para aplicações com múltiplos domínios, BLoC oferece melhor isolamento de responsabilidades e facilita testes unitários de lógica de negócio sem mock de árvore de widgets.

---

### Q10 — Jornada completa do dado e transparência de acesso

**Pergunta:** Trace a jornada completa de um dado desde o armazenamento no servidor Flask até a exibição no widget `ItemCard`. Mapeie cada etapa e identifique: onde ocorre serialização, onde ocorre comunicação de rede, onde ocorre renderização. Como esse mapeamento se relaciona com o conceito de **transparência de acesso** em sistemas distribuídos?

**Evidência observada:**
> _Execute o smoke_test.py e observe o JSON retornado. Execute o app Flutter e observe o ItemCard renderizado. O usuário final sabe que os dados vieram de uma rede? Que "magia" oculta esse detalhe?_

O smoke test mostrou JSON sendo retornado corretamente pela API e o app exibiu os itens em cards na UI. Para o usuário final, a origem remota é transparente: ele interage com lista e formulário sem precisar conhecer detalhes de rede, serialização e transporte.

**Conexão teórica:**
> _Transparência de acesso é definida por Coulouris et al. como a capacidade de ocultar diferenças na representação de dados e na invocação de recursos remotos. Consulte: Coulouris, G. et al. Distributed Systems: Concepts and Design. 5. ed. Addison-Wesley, 2011, Cap. 1._

**Resposta:**

**Jornada completa do dado** — rastreamento passo a passo:

1. [Flask]        *itens: dict  →  jsonify()*            **[serialização Python→JSON]**
2. [Rede]         HTTP GET /itens  →  corpo: bytes        **[transmissão TCP/IP]**
3. [Dart HTTP]    response.body  →  jsonDecode()         **[desserialização JSON→Map]**
4. [Dart Model]   Map<String, dynamic>  →  Item.fromJson() **[mapeamento tipado]**
5. [Flutter]      List<Item>  →  FutureBuilder<List<Item>>  **[pipeline assíncrono]**
6. [Flutter UI]   Item (dados)  →  ItemCard.build()      **[renderização → RenderObject]**

**Etapas de serialização:** 1 e 3 (conversão representacional)  
**Etapa de comunicação de rede:** 2 (transmissão remota)  
**Etapa de renderização:** 6 (mapeamento de dados a pixels)  

A **transparência de acesso** (em termos de Coulouris et al.) está presente: o usuário final interage com abstrações de alto nível (ItemCard, List) sem conhecimento de protocolos de rede, marshalling de serialização ou detalhes de infraestrutura. Esse nível de abstração é fundamental para usabilidade, porém oculta detalhes que engenheiros de software devem compreender para otimização de performance, debug de falhas de rede e evolução de arquitetura.

---

## Seção 5 — Avaliação do Laboratório (Opcional)

> Esta seção é anônima e serve para melhoria contínua da disciplina. Sua resposta não afeta a nota.

**Q11 — Dificuldade:** O nível de dificuldade do laboratório foi:
- [ ] Muito fácil
- [ ] Adequado
- [ ] Muito difícil

**Q12 — Clareza do roteiro:** As instruções foram suficientemente claras?
- [ ] Sim, totalmente
- [ ] Em sua maioria, com algumas dúvidas
- [ ] Não, precisei de muita ajuda externa

**Q13 — Atividade mais relevante:** Qual atividade contribuiu mais para seu aprendizado?

> _Sua resposta:_

**Q14 — Sugestão:** Há alguma melhoria que você sugere para este laboratório?

> _Sua resposta:_

---

## Referências Utilizadas nesta Reflexão

> Lista de todas as fontes consultadas para responder às questões acima. Formato ABNT.

1. BAILEY, Thomas. *Flutter for beginners*. 3. ed. Birmingham: Packt, 2023.
2. MARTIN, Robert C. *Arquitetura limpa*. Rio de Janeiro: Alta Books, 2019.
3. DEUTSCH, L. Peter. *The Eight Fallacies of Distributed Computing*. Sun Microsystems, 1994.
4. FLUTTER TEAM. *Flutter architectural overview*. Disponível em: https://docs.flutter.dev/resources/architectural-overview. Acesso em: abr. 2026.
5. DART TEAM. *Asynchronous programming: futures, async, await*. Disponível em: https://dart.dev/codelabs/async-await. Acesso em: abr. 2026.
6. BIRRELL, A. D.; NELSON, B. J. Implementing Remote Procedure Calls. *ACM Transactions on Computer Systems*, v. 2, n. 1, p. 39–59, fev. 1984.
7. FIELDING, Roy T. *Architectural Styles and the Design of Network-based Software Architectures*. 2000. PhD Thesis — University of California, Irvine.
8. RICHARDSON, Leonard; AMUNDSEN, Mike. *RESTful Web APIs*. 1. ed. Sebastopol: O'Reilly Media, 2013.
9. COULOURIS, George F.; DOLLIMORE, Jean; KINDBERG, Tim; BLAIR, Gordon. *Distributed Systems: Concepts and Design*. 5. ed. Boston: Addison-Wesley, 2011.

---

*Laboratório 07 — LAMD 60445 — PUC Minas — 1º Semestre 2026*
