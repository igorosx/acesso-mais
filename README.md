# É Acessível?

App Flutter para descobrir se um lugar de Belo Horizonte e região é acessível
para pessoas com deficiência. A pessoa busca um parque, restaurante, hotel ou
outro lugar e vê uma lista de itens de acessibilidade (rampa, banheiro
adaptado, Libras, piso tátil...) com **Sim**, **Não** ou **Sem informação**.

## De onde vêm as respostas

- **Google:** dados de acessibilidade do Google Places, quando existem.
- **Comunidade:** avaliações feitas no app. Um item só é confirmado com pelo
  menos **3 avaliações** e **75% de concordância** (`lib/models/consolidacao.dart`).

Quando falta informação, o app monta uma mensagem pronta para perguntar ao
estabelecimento pelo WhatsApp ou por telefone.

O perfil escolhido (mobilidade, visual, auditiva, intelectual, autismo e
sensorial) define quais itens aparecem primeiro. Ele fica salvo só no celular.

## Estrutura

```
lib/
  main.dart                 início do app e conexão com o Supabase
  models/
    local.dart              lugar, itens de acessibilidade e seus códigos
    avaliacao.dart          avaliação da comunidade
    consolidacao.dart       junta Google + comunidade
    perfil.dart             perfil de deficiência e tamanho do texto
  data/
    lugares_service.dart    busca de lugares e telefone (funções do Supabase)
    avaliacoes_repository.dart  ler, enviar e denunciar avaliações
    dispositivo.dart        código aleatório do celular
  screens/                  telas: busca, detalhe do lugar, avaliar
  widgets/                  botão de voz e seletor de perfil
supabase/
  migrations/               estrutura do banco (tabelas, funções, permissões)
  functions/                funções que chamam a API do Google
test/                       testes
```

## Itens de acessibilidade

A lista fica em `itensAcessibilidade`, em `lib/models/local.dart`. Cada item
tem um **código fixo** (ex.: `banheiro`), que é o que fica salvo nas
avaliações. O nome que aparece na tela pode mudar à vontade, mas **não mude o
código** de um item que já existe, senão as avaliações antigas dele se perdem.

## Rodar no celular

```bash
flutter pub get
flutter run --release
```

## Testes

```bash
flutter test
```

## Banco de dados (Supabase)

O banco fica no projeto `acesso-mais` do Supabase. Para mudar a estrutura,
crie um arquivo novo em `supabase/migrations/` e aplique no projeto. As
funções `buscar-lugares` e `detalhes-lugar` precisam do segredo
`GOOGLE_PLACES_API_KEY` configurado no Supabase.

Privacidade:
- o telefone de quem avalia fica na tabela `contatos_avaliacao`, que o app não
  consegue ler;
- o código do celular (`dispositivo_hash`) também não pode ser lido pelo app.

## Publicar na Play Store

A versão final é assinada com a chave definida em `android/key.properties`
(esse arquivo e a chave **não vão para o GitHub**). Sem ele, o app é assinado
com a chave de teste, que serve para instalar no seu celular mas não para a
loja.
