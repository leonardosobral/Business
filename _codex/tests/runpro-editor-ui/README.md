# Testes de interface do editor de provas

Execute na raiz do projeto com JDK 17+, Lucee (bibliotecas do CommandBox), Node.js, Playwright e Google Chrome. Para usar o Chromium instalado pelo Playwright, defina `BROWSER_CHANNEL=chromium`. Se o Playwright estiver instalado fora do projeto, aponte `NODE_PATH` para a pasta `node_modules` correspondente.

```sh
preview="$(mktemp -d)"
java -cp "${LUCEE_LIB:-$HOME/.CommandBox/lib}/*" _codex/tests/runpro-editor-ui/Render.java "$preview" &&
node _codex/tests/runpro-editor-ui/browser.cjs "$preview"
```

O teste renderiza os modelos do editor em um diretório temporário e usa os estilos e scripts locais do RunPro. Para cada execução, use uma nova pasta. As imagens de exemplo ficam em `global-390.png` e `global-1440.png` nessa pasta.

Os dados, as permissões e a disponibilidade dos serviços de revisão e de inscrições são simulados. Nenhum banco, serviço de autenticação ou envio de formulário é necessário. O navegador bloqueia requisições externas e reprova tentativas de envio.

A suíte cobre criação, edição, leitura delegada, nome longo, navegação por teclado, seleção de seções locais e links para Conversões. Também confere os filtros, a manutenção do rascunho, a confirmação ao excluir e o tamanho dos controles nas larguras de 320, 390, 768 e 1440 px. Ela não valida operações de escrita nem o recebimento de dados das plataformas de inscrição.
