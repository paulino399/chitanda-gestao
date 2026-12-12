# CHITANDA Gestão — Etapa 3.1

Refactorização do protótipo da etapa 1. Mantém as imagens, identidade visual e 17 entradas de navegação. A demonstração não autentica, não consulta e não escreve na base de dados. Não publicar como aplicação operacional.

## Executar no Windows
Extrair o ZIP para uma pasta nova. Abrir a pasta `chitanda-gestao` no VS Code. No terminal PowerShell:

```powershell
npm.cmd run check
npm.cmd run dev
```

O segundo comando necessita de Internet na primeira utilização para obter live-server. Abrir http://127.0.0.1:5500. Alternativa se Python estiver instalado: `python -m http.server 5500 --bind 127.0.0.1`. Não abrir index.html directamente com file://, pois os módulos ES necessitam de HTTP.

## Estrutura
- assets: imagens originais da marca.
- css: estilos responsivos originais, com pequenos ajustes.
- js/core: catálogo de módulos e utilitários DOM.
- js/components: navegação reutilizável.
- js/modules/dashboard: painel demonstrativo e orçamento previsto.
- js/config: configuração pública Supabase, vazia por defeito.
- js/services: adaptadores de cliente, sessão e dashboard, ainda não ligados à interface.
- js/app.js: ponto de entrada e coordenação da demonstração.
- docs: contrato de integração e próximos passos.

## Segurança
Nunca inserir service_role, sb_secret_, palavra-passe PostgreSQL ou tokens privados. A chave publishable/anon é pública; RLS e RPC são a autoridade de acesso. Não confiar nas permissões do menu. Não introduzir dados reais nesta versão. Os adaptadores não são chamados pelo app.js. A etapa 3.2 implementará login real, gestão de sessão, logout e protecção da interface. A versão do SDK no adaptador é provisória e deve ser revista antes da ligação real.

Imagens ilustrativas do protótipo, não fotografias reais da empresa.
