# Erro de API no app da Play Store ("Failed host lookup")

## O que acontece

No emulador o app funciona; no celular com o app instalado pela Play Store aparece algo como:

- **Failed host lookup: 'minharotina-api-....azurewebsites.net'**
- **No address associated with hostname**

Isso é falha de **resolução DNS**: o aparelho não consegue transformar o nome do servidor da API em endereço IP.

## Causas mais comuns

1. **Rede do celular (Wi‑Fi ou dados móveis)**  
   O DNS dessa rede não está resolvendo o host da API (operadora, roteador, firewall, etc.).

2. **API fora do ar ou URL errada**  
   O App Service no Azure pode estar parado, removido ou com a URL alterada.

3. **Diferença emulador x aparelho**  
   O emulador usa a rede (e o DNS) do PC, onde o nome resolve. No celular, outra rede = outro DNS.

## O que fazer

### 1. Testar a API no próprio celular

No **navegador do celular** (na mesma rede em que o app falha), abra:

`https://minharotina-api-hpgab2apete8b7fx.brazilsouth-01.azurewebsites.net/api/v1/...`

- Se **não abrir** (erro de site inacessível / não encontrado): o problema é rede/DNS ou a API está parada/incorreta.
- Se **abrir**: a API está acessível; pode ser algo específico do app (já mitigado com a mensagem amigável e a permissão INTERNET).

### 2. Testar em outra rede

- Se estiver em **Wi‑Fi**: testar em **dados móveis** (ou outro Wi‑Fi).
- Se estiver em **dados móveis**: testar em **Wi‑Fi**.

Se em uma rede funcionar e em outra não, o problema é DNS/rede da rede que falha.

### 3. Conferir o Azure

- No portal Azure, ver se o **App Service** da API está **Running**.
- Confirmar se a URL do app é mesmo:  
  `https://minharotina-api-hpgab2apete8b7fx.brazilsouth-01.azurewebsites.net`

### 4. O que já foi ajustado no app

- **Permissão INTERNET** declarada no `AndroidManifest.xml` (recomendado para release).
- Em erro de rede (host lookup, SocketException, etc.), o app mostra:  
  *"Não foi possível conectar. Verifique sua internet e tente novamente."*  
  em vez da mensagem técnica.

## Resumo

O erro **não é** de build ou de configuração diferente entre emulador e Play Store: a mesma URL é usada. O problema é **rede/DNS no aparelho** ou **API indisponível**. Testar a URL no navegador do celular e em outra rede costuma mostrar a causa.
