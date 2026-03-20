/// Cinco mensagens padrão (versículos bíblicos) usadas ao iniciar quando não há mensagens na API.
class DefaultMessages {
  DefaultMessages._();

  static const List<({String text, String reference, bool isDefault})> verses = [
    (text: 'Jesus cuida de você todos os dias.', reference: 'Mateus 6:26', isDefault: true),
    (text: 'O Senhor é meu pastor; nada me faltará.', reference: 'Salmos 23:1', isDefault: false),
    (text: 'Não temas, porque eu sou contigo.', reference: 'Isaías 41:10', isDefault: false),
    (text: 'Tudo posso naquele que me fortalece.', reference: 'Filipenses 4:13', isDefault: false),
    (text: 'Deus é amor.', reference: '1 João 4:8', isDefault: false),
  ];
}
