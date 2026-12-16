import '../models/local.dart';

const _s = Status.sim;
const _n = Status.nao;
const _d = Status.desconhecido;

const locaisExemplo = <Local>[
  Local(
    id: '1',
    nome: 'Parque Exemplo',
    categoria: 'Parque',
    bairro: 'Centro',
    telefone: '5531900000001',
    recursos: [
      Recurso('Entrada sem degraus ou com rampa', _s),
      Recurso('Banheiro adaptado', _s),
      Recurso('Piso tátil', _n),
      Recurso('Vaga de estacionamento reservada', _s),
      Recurso('Intérprete de Libras ou atendimento em Libras', _n),
    ],
  ),
  Local(
    id: '2',
    nome: 'Restaurante Exemplo',
    categoria: 'Restaurante',
    bairro: 'Savassi',
    telefone: '5531900000002',
    recursos: [
      Recurso('Entrada sem degraus ou com rampa', _d),
      Recurso('Banheiro adaptado', _d),
      Recurso('Cardápio em Braille ou digital acessível', _d),
      Recurso('Espaço de circulação para cadeira de rodas', _d),
      Recurso('Ambiente com pouco ruído', _d),
    ],
  ),
  Local(
    id: '3',
    nome: 'Hotel Exemplo',
    categoria: 'Hotel',
    bairro: 'Funcionários',
    telefone: '5531900000003',
    recursos: [
      Recurso('Entrada sem degraus ou com rampa', _s),
      Recurso('Quarto adaptado', _d),
      Recurso('Banheiro adaptado', _d),
      Recurso('Elevador com sinalização em Braille', _n),
      Recurso('Aceita cão-guia', _s),
    ],
  ),
];