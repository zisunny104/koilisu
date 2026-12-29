<!DOCTYPE html>
<html id="html">

<head>
    <meta charset="UTF-8">
    <title>{APP_DISPLAY_NAME} - KoiLiSu</title>
    <meta name="viewport" content="width=device-width, initial-scale=1, shrink-to-fit=no">
    <meta name="referrer" content="strict-origin-when-cross-origin">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/tocas-ui/5.7.0/tocas.min.css"
        integrity="sha512-F4xj0Qcc6/jwQjpN70mZP1F5edUVg/WbWEYqUu1FEnvZFAg5IxvBAlNgji+6547uhPtaO14HmBdMhsZ19fHVSw=="
        crossorigin="anonymous">
    <script src="https://cdnjs.cloudflare.com/ajax/libs/tocas-ui/5.7.0/tocas.min.js"
        integrity="sha512-nzuAF7sDvUg8SagRIjY6B5mXfwuMW/3fOU/LITsIukL7PVzfN1srR+2GSfqYr53gRkq8B2y0Sb7Z66ZRMmtxdg=="
        crossorigin="anonymous"></script>

    <link rel="stylesheet" href="<?= htmlspecialchars(rtrim(str_replace('\\', '/', str_replace($_SERVER['DOCUMENT_ROOT'], '', __DIR__)), '/')) ?>/css/a11y.css">

    <style type="text/css">
    /* 現代 sticky footer 版面 */
    * {
        box-sizing: border-box;
    }

    body {
        margin: 0;
        padding: 0;
        display: flex;
        flex-direction: column;
        min-height: 100vh;
    }

    #app-footer {
        padding-inline: 0;
    }

    .main-content {
        flex: 1;
    }

    .segment {
        max-width: 300px;
    }

    .action-buttons {
        display: grid;
        gap: 10px;
        margin-top: 20px;
    }

    .button-row {
        display: grid;
        grid-template-columns: 1fr;
        gap: 10px;
    }

    .sr-only {
        position: absolute;
        width: 1px;
        height: 1px;
        padding: 0;
        margin: -1px;
        overflow: hidden;
        clip: rect(0, 0, 0, 0);
        white-space: nowrap;
    }

    .footer-plain-link {
        display: inline-block;
        min-height: 24px;
        line-height: 24px;
        color: inherit;
        text-decoration: none;
    }

    /* 顏色不可寫死，沿用 .ts-button 預設色才能跟著深淺色模式變化 */
    .ts-button.footer-action-button {
        --height: 24px;
        min-width: 0;
        padding: 0 .65em;
        border-width: 1px;
        font-size: .8em;
    }

    /* <480px 時主題切換器改垂直堆疊，grid 本身不加 mobile:is-stacked */
    @media (max-width: 480px) {
        .ts-selection.theme-switcher-stacked {
            flex-direction: column;
            height: auto;
            align-items: stretch;
            gap: 0.2rem;
            padding: 0.35rem;
            border-radius: var(--ts-border-radius-container, 8px);
        }

        .ts-selection.theme-switcher-stacked .item .text {
            width: 100%;
        }
    }
    </style>
    <script id="clientEventHandlersJS" language="javascript" type="text/javascript">
    // 驗證函式範例
    function validateInput(input) {
        // TODO: 根據工具需求實作驗證邏輯
        return input && input.trim().length > 0;
    }

    // 主要功能函式
    function executeMainFunction(input) {
        if (!validateInput(input)) {
            alert("請輸入有效的資料");
            return false;
        }

        // TODO: 實作主要功能邏輯
        alert("功能執行成功！輸入：" + input);
        return false;
    }

    // 生成動態按鈕
    function generateActionButtons() {
        const inputText = document.getElementById("mainInput").value;
        const buttonContainer = document.getElementById("actionButtons");
        buttonContainer.innerHTML = ''; // Clear existing buttons

        // 分割輸入（支援多種分隔符）
        const inputs = inputText.split(/[\s,，]+/)
            .map(item => item.trim())
            .filter(item => item.length > 0);

        // 篩選有效輸入
        const validInputs = inputs.filter(item => validateInput(item));

        // 只在有有效輸入時顯示按鈕
        if (validInputs.length > 0) {
            validInputs.forEach(input => {
                const buttonRow = document.createElement("div");
                buttonRow.className = "button-row";

                // 建立動作按鈕
                const button = document.createElement("button");
                button.className = "ts-button is-circular is-primary";
                button.innerHTML = `<span class="ts-icon is-{ICON_NAME}-icon"></span>執行 「 ${input} 」`;
                button.onclick = () => executeMainFunction(input);

                // 將按鈕加入按鈕行
                buttonRow.appendChild(button);

                // 將按鈕行加入容器
                buttonContainer.appendChild(buttonRow);
            });
        }
    }
    </script>
</head>

<body class="is-rounded">
    <div class="main-content">
        <div class="ts-container is-narrow has-vertically-padded-big">
            <div class="content">
                <div class="ts-header is-huge is-icon is-heavy">
                    <div class="ts-icon is-{ICON_NAME}-icon"></div>
                    {APP_DISPLAY_NAME} <span style="font-size:1rem;color:#888;">v1.0.0</span>
                </div>

                <div class="ts-box has-top-spaced-large" style="width: 100%">
                    <div class="ts-content">
                        <div class="ts-wrap is-vertical">
                            <div class="ts-text is-label">{INPUT_LABEL}</div>
                            <div class="ts-input is-start-icon is-underlined">
                                <span class="ts-icon is-{INPUT_ICON}-icon"></span>
                                <input type="text" id="mainInput" placeholder="{INPUT_PLACEHOLDER}"
                                    onchange="generateActionButtons()" onkeyup="generateActionButtons()">
                            </div>

                            <div id="actionButtons" class="action-buttons">
                                <!-- Action buttons will be generated here -->
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <!-- 參考範本，僅供複製，不會被工具直接 include／require -->
    <div id="app-footer" class="ts-content is-secondary is-vertically-padded">
        <div class="ts-container is-narrow">
            <div class="ts-grid">
                <div class="column is-fluid">
                    <div class="ts-wrap is-vertical is-compact">
                        <div class="ts-text is-description">
                            <a href="/koilisu/" class="footer-plain-link">KoiLiSu 開利手</a> -
                            讓工具使用更順手的開放專案 | <a href="https://toka.dev" target="_blank" rel="noopener noreferrer" class="footer-plain-link">prjToka</a>
                        </div>
                        <div class="ts-wrap is-middle-aligned is-compact">
                            <!-- License 按鈕不內建 modal，請自行實作點擊後顯示授權內容 -->
                            <button type="button" id="btn-license" class="ts-button is-small is-start-icon footer-action-button">
                                <span class="ts-icon is-copyright-icon" aria-hidden="true"></span>
                                License
                            </button>
                            <span class="ts-text is-description">|</span>
                            <a href="https://github.com/zisunny104/{APP_NAME}" target="_blank" rel="noopener noreferrer" class="ts-button is-small is-start-icon footer-action-button">
                                <svg class="ts-icon" width="14" height="14" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
                                    <path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.013 8.013 0 0016 8c0-4.42-3.58-8-8-8z"/>
                                </svg>
                                View on GitHub<span class="sr-only"> (在新視窗開啟)</span>
                            </a>
                        </div>
                    </div>
                </div>
                <div class="column is-end-aligned">
                    <div class="ts-wrap is-top-aligned" style="height:100%">
                        <div class="ts-selection is-circular is-compact mobile:theme-switcher-stacked" role="radiogroup" aria-label="佈景主題切換">
                            <label class="item">
                                <input type="radio" name="theme" value="light" id="theme-light">
                                <div class="text">淺色</div>
                            </label>
                            <label class="item">
                                <input checked type="radio" name="theme" value="system" id="theme-system">
                                <div class="text">系統</div>
                            </label>
                            <label class="item">
                                <input type="radio" name="theme" value="dark" id="theme-dark">
                                <div class="text">深色</div>
                            </label>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <script>
    // 深淺色模式功能
    function setTheme(theme) {
        document.body.className = theme === 'system'
            ? 'is-rounded'
            : `is-rounded is-${theme}`;

        // Save theme preference to cookie
        const secure = location.protocol === 'https:' ? '; Secure' : '';
        document.cookie = `preferred-theme=${theme}; path=/; max-age=31536000; SameSite=Lax${secure}`; // 1 year
    }

    function getPreferredTheme() {
        const cookies = document.cookie.split(';');
        for (let cookie of cookies) {
            const [name, value] = cookie.trim().split('=');
            if (name === 'preferred-theme') {
                return value;
            }
        }
        return 'system'; // Default theme
    }

    // 初始化主題
    document.addEventListener('DOMContentLoaded', function() {
        const preferredTheme = getPreferredTheme();
        const themeRadio = document.getElementById(`theme-${preferredTheme}`);
        if (themeRadio) {
            themeRadio.checked = true;
            setTheme(preferredTheme);
        }
    });

    // Theme change event listeners
    document.getElementById('theme-light').addEventListener('change', function () {
        if (this.checked) {
            setTheme('light');
        }
    });

    document.getElementById('theme-dark').addEventListener('change', function () {
        if (this.checked) {
            setTheme('dark');
        }
    });

    document.getElementById('theme-system').addEventListener('change', function () {
        if (this.checked) {
            setTheme('system');
        }
    });
    </script>
</body>

</html>