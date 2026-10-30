return {
    {
        "milanglacier/minuet-ai.nvim",
        dependencies = { "nvim-lua/plenary.nvim" },
        event = { "BufReadPre", "BufNewFile" },
        cmd = "Minuet",
        keys = {
            { "<leader>ua", "<cmd>Minuet virtualtext toggle<CR>", desc = "AI completion" },
        },
        opts = {
            provider = "openai_fim_compatible",
            n_completions = 1,
            context_window = 1024,
            request_timeout = 3,
            provider_options = {
                openai_fim_compatible = {
                    api_key = "TERM",
                    name = "Ollama",
                    end_point = "http://localhost:11434/v1/completions",
                    model = "qwen2.5-coder:1.5b-base",
                    optional = { max_tokens = 64, top_p = 0.9 },
                },
            },
            virtualtext = {
                auto_trigger_ft = { "*" },
                show_on_completion_menu = true,
                auto_trigger_ignore_ft = { "markdown", "typst", "text", "gitcommit", "NvimTree", "oil", "snacks_input" },
                keymap = {
                    accept = "<A-A>",
                    accept_line = "<A-a>",
                    accept_n_lines = "<A-z>",
                    prev = "<A-I>",
                    next = "<A-i>",
                    dismiss = "<A-e>",
                },
            },
        },
    },
}
