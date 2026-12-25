{pkgs, ...}:
{
    programs.nvf = {
        enable = true;
        settings = {
            vim = {
                ui = {
                    borders = {
                        plugins = {
                            nvim-cmp = {
                                enable = true;
                                style = "rounded";
                            };
                        };
                    };
                };
                keymaps = [
                    {
                        key = "<C-k>";
                        mode = "n";
                        silent = true;
                        action = "<cmd>lua vim.lsp.buf.hover({ focusable = false })<cr>";
                    }
                ];
                maps = {
                    normal = {
                        # Map Ctrl-n in normal mode
                        "<C-n>" = {
                            action = "<cmd>NvimTreeToggle<CR>";
                            silent = true;
                            desc = "Toggle file explorer";
                        };
                        # Map space-v in normal mode
                        "<C-t>" = {
                            action = "<cmd>ToggleTerm size=10<CR>";
                            silent = true;
                            desc = "Toggle terminal";
                        };
                        # Mapping for fzf-lua
                        "<C-f>" = {
                            action = "<cmd>FzfLua files<CR>";
                            silent = true;
                            desc = "Let search the files";
                        };
                        "<C-r>" = {
                            action = "<cmd>FzfLua live_grep<CR>";
                            silent = true;
                            desc = "Search for strings live";
                        };
                        "<C-b>" = {
                            action = "<cmd>FzfLua buffers<CR>";
                            silent = true;
                            desc = "Open the list of buffers";
                        };
                    };
                    terminal = {
                        # Map space-v in normal mode
                        "<C-t>" = {
                            action = "<cmd>ToggleTerm size=10<CR>";
                            silent = true;
                            desc = "Toggle terminal";
                        };
                    };
                };

                options = {
                    autoindent = true;
                    smartindent = true;
                    cindent = true;
                    expandtab = true;
                    tabstop = 4;
                    shiftwidth = 4;
                    softtabstop = 4;
                    termguicolors = true;
                };
                
                formatter.conform-nvim = {
                    presets = {
                        csharpier.enable = true;
                    };
                };

                treesitter = {
                    enable = true;
                    highlight.enable = true;
                    indent.enable = true;
                };

                fzf-lua.enable = true;

                visuals.indent-blankline = {
                    enable = true;
                    setupOpts.scope.enabled = true;
                };


                statusline.lualine = {
                    enable = true;
                    setupOpts = {
                        options = {
                            theme = {
                                normal = {
                                    a = {
                                        fg = "#1e1e2e";
                                        bg = "#c191ff";
                                        gui = "bold";
                                    };
                                    b = {
                                        fg = "#bdbdbd";
                                        bg = "NONE";
                                    };
                                    c = {
                                        fg = "#84c26b";
                                        bg = "NONE";
                                    };
                                };

                                insert = {
                                    a = {
                                        fg = "#1e1e2e";
                                        bg = "#84c26b";
                                        gui = "bold";
                                    };
                                };

                                visual = {
                                    a = {
                                        fg = "#1e1e2e";
                                        bg = "#65c3cc";
                                        gui = "bold";
                                    };
                                };

                                replace = {
                                    a = {
                                        fg = "#1e1e2e";
                                        bg = "#ed8796";
                                        gui = "bold";
                                    };
                                };

                                command = {
                                    a = {
                                        fg = "#1e1e2e";
                                        bg = "#e5c07b";
                                        gui = "bold";
                                    };
                                };

                                inactive = {
                                    a = {
                                        fg = "#45475a";
                                        bg = "NONE";
                                    };
                                    b = {
                                        fg = "#45475a";
                                        bg = "NONE";
                                    };
                                    c = {
                                        fg = "#45475a";
                                        bg = "NONE";
                                    };
                                };
                            };

                            component_separators = {
                                left = "|";
                                right = "|";
                            };

                            section_separators = {
                                left = "";
                                right = "";
                            };

                            globalstatus = true;
                        };
                    };
                };

                telescope.enable = true;
                autocomplete.nvim-cmp = {
                    enable = true;
                };
                lsp = {
                    enable = true;
                    lspconfig = {enable = true;};
                    servers = {
                        html = {
                            capabilities = { 
                                textDocument = { 
                                    completion = { 
                                        completionItem = { 
                                            snippetSupport = true; 
                                        }; 
                                    }; 
                                }; 
                            };
                            cmd = ["vscode-html-language-server" "--stdio"];
                            filetypes = ["html" "htmlangular"];
                        };
                        tailwindcss-language-server = {
                            capabilities = { 
                                textDocument = { 
                                    completion = { 
                                        completionItem = { 
                                            snippetSupport = true; 
                                        }; 
                                    }; 
                                }; 
                            };
                            root_markers = ["tailwind.config.js" "postcss.config.js" "package.json" ".git"];
                            cmd = ["tailwindcss-language-server" "--stdio"];
                            filetypes = ["aspnetcorerazor" "astro" "astro-markdown" "blade" "clojure" "django-html" "htmldjango" "edge" "eelixir" "elixir" "ejs" "erb" "eruby" "gohtml" "gohtmltmpl" "haml" "handlebars" "hbs" "html" "htmlangular" "html-eex" "heex" "jade" "leaf" "liquid" "markdown" "mdx" "mustache" "njk" "nunjucks" "php" "razor" "slim" "twig" "css" "less" "postcss" "sass" "scss" "stylus" "sugarss" "javascript" "javascriptreact" "reason" "rescript" "vue" "svelte" "templ"];
                            settings = {
                                tailwindCSS = {
                                    includeLanguages = {
                                        htmlangular = "html";
                                    };
                                };
                            };
                        };
                        gdscript = {
                            capabilities = {
                                textDocument = {
                                    completion = { dynamicRegistration = true; };
                                    hover = { dynamicRegistration = true; };
                                };
                                filetypes = ["gd" "gdshader"];
                            };
                        };
                    };
                };
                languages = {
                    enableTreesitter = true;
                    nix.enable = true;
                    clang.enable = true;
                    python.enable = true;
                    go.enable = true;
                    html = {
                        enable = true;
                        treesitter = {
                            enable = true;
                            autotagHtml = true;
                        };
                    };
                    css.enable = true;
                    typescript.enable = true;
                    markdown.enable = true;
                    csharp = {
                        enable = true;
                        format = {
                            enable = true;
                            type = ["csharpier"];
                        };
                        lsp = {
                            enable = true;
                            servers = ["roslyn-ls"];
                        };
                        treesitter.enable = true;
                    };
                };
                extraPlugins = {
                    vscode-nvim = {
                        package = pkgs.vimPlugins.vscode-nvim;
                        setup = ''
              do
              -- Halfmoon's colours. It writes them to a file whenever its palette
              -- changes, and open windows follow. Without that file, these are used.
              local fallback = {
                back = "#303446", deep = "#1e1f22", pill = "#292c3c", raised = "#414559",
                text = "#ffffff", white = "#bdbdbd", dim = "#bcbec4", grey = "#737994",
                accent = "#c191ff", ink = "#1e1e2e", selection = "#4a4f69",
                red = "#ed8796", green = "#84c26b", yellow = "#e5c07b", blue = "#6c95eb",
                magenta = "#e791bc", cyan = "#65c3cc", orange = "#ce9178", purple = "#c191ff", mint = "#38c596",
                removed = "#4f3f50", removedStrong = "#69485a", added = "#41504d", addedStrong = "#4d6452",
                found = "#665e56", foundNow = "#7c615e",
              }
              local file = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/halfmoon/colours/nvim.json"

              local function colours()
                local c = vim.deepcopy(fallback)
                local f = io.open(file, "r")
                if not f then return c end
                local text = f:read("*a")
                f:close()
                local ok, own = pcall(vim.json.decode, text)
                if ok and type(own) == "table" then
                  for name in pairs(fallback) do
                    if type(own[name]) == "string" and own[name]:match("^#%x%x%x%x%x%x$") then
                      c[name] = own[name]
                    end
                  end
                end
                return c
              end

              local current = colours()

              local function theme(c)
                require("vscode").setup({
                  style = "dark",
                  color_overrides = {
                    vscFront = c.text, vscBack = c.back, vscLineNumber = c.text,
                    vscTabCurrent = c.back, vscTabOther = c.pill, vscTabOutside = c.deep,
                    vscLeftDark = c.pill, vscLeftMid = c.raised, vscLeftLight = c.grey,
                    vscPopupFront = c.text, vscPopupBack = c.pill,
                    vscPopupHighlightBlue = c.selection, vscPopupHighlightGray = c.raised, vscPopupHighlightLightBlue = c.selection,
                    vscSplitLight = c.grey, vscSplitDark = c.raised, vscSplitThumb = c.raised,
                    vscCursorDarkDark = c.pill, vscCursorDark = c.raised, vscCursorLight = c.accent, vscSelection = c.selection,
                    vscDiffRedDark = c.removed, vscDiffRedLight = c.removedStrong, vscDiffRedLightLight = c.red,
                    vscDiffGreenDark = c.added, vscDiffGreenLight = c.addedStrong,
                    vscSearch = c.found, vscSearchCurrent = c.foundNow,
                    vscGitAdded = c.green, vscGitModified = c.yellow, vscGitDeleted = c.red, vscGitRenamed = c.mint,
                    vscGitUntracked = c.mint, vscGitIgnored = c.grey, vscGitStageModified = c.yellow, vscGitStageDeleted = c.red,
                    vscGitConflicting = c.red, vscGitSubmodule = c.blue,
                    vscContext = c.raised, vscContextCurrent = c.grey, vscFoldBackground = c.pill, vscSuggestion = c.grey,
                    vscGray = c.grey, vscViolet = c.purple, vscBlue = c.blue, vscAccentBlue = c.cyan, vscDarkBlue = c.selection,
                    vscMediumBlue = c.blue, vscDisabledBlue = c.dim, vscLightBlue = c.white, vscGreen = c.green,
                    vscBlueGreen = c.mint, vscLightGreen = c.magenta, vscRed = c.red, vscOrange = c.orange, vscLightRed = c.red,
                    vscYellowOrange = c.yellow, vscYellow = c.yellow, vscDarkYellow = c.yellow, vscPink = c.magenta,
                    vscDimHighlight = c.raised, vscUiBlue = c.blue, vscUiOrange = c.orange,
                  },
                  group_overrides = {
                    Normal = { fg = c.text, bg = c.back },
                    NormalNC = { fg = c.text, bg = c.back },
                    SignColumn = { bg = c.back },
                    EndOfBuffer = { fg = c.back, bg = c.back },

                    -- Variables
                    ["@variable"] = { fg = c.white },
                    ["@variable.member"] = { fg = c.cyan },
                    ["@variable.parameter"] = { fg = c.red },
                    ["@parameter"] = { fg = c.red },

                    -- Functions and methods
                    ["@function"] = { fg = c.mint, bold = true },
                    ["@function.call"] = { fg = c.mint, bold = true },
                    ["@function.method"] = { fg = c.mint, bold = true },
                    ["@function.method.call"] = { link = "@function.method" },

                    -- Keywords and control flow
                    ["@keyword"] = { fg = c.blue },
                    ["@keyword.conditional"] = { fg = c.blue, bold = true },
                    ["@keyword.repeat"] = { fg = c.blue, bold = true },
                    ["@keyword.return"] = { fg = c.blue },
                    ["@keyword.exception"] = { fg = c.blue },

                    -- Constants and booleans
                    ["@boolean"] = { fg = c.blue, italic = true },
                    ["@number"] = { fg = c.magenta, bold = true },
                    ["@float"] = { fg = c.magenta, bold = true },
                    ["@constant"] = { fg = c.magenta },

                    -- Types and classes
                    ["@type"] = { fg = c.purple },
                    ["@type.builtin"] = { fg = c.purple },
                    ["@constructor"] = { fg = c.purple, bold = true },
                    ["@lsp.type.class"] = { fg = c.purple, bold = true },
                    ["@lsp.type.interface"] = { fg = c.purple },
                    ["@lsp.type.enum"] = { fg = c.purple },

                    -- Comments
                    ["@comment"] = { fg = c.green, italic = true },
                    ["Comment"] = { fg = c.green, italic = true },

                    -- Traditional Vim syntax fallbacks
                    Keyword = { fg = c.blue },
                    Conditional = { fg = c.blue, bold = true },
                    Repeat = { fg = c.blue, bold = true },
                    Function = { fg = c.mint, bold = true },
                    Type = { fg = c.purple },
                    Number = { fg = c.magenta, bold = true },
                    Boolean = { fg = c.blue, italic = true },
                  },
                })
                vim.cmd.colorscheme("vscode")
              end

              local function tree()
                local c = current
                local set = vim.api.nvim_set_hl
                set(0, "NvimTreeNormal", { fg = c.white, bg = c.back })
                set(0, "NvimTreeNormalNC", { fg = c.white, bg = c.back })
                set(0, "NvimTreeEndOfBuffer", { fg = c.back, bg = c.back })
                set(0, "NvimTreeWinSeparator", { fg = c.raised, bg = c.back })
                set(0, "NvimTreeFolderName", { fg = c.white, bg = c.back })
                set(0, "NvimTreeOpenedFolderName", { fg = c.blue, bg = c.back, bold = true })
                set(0, "NvimTreeRootFolder", { fg = c.blue, bg = c.back, bold = true })
                set(0, "NvimTreeIndentMarker", { fg = c.grey, bg = c.back })
                set(0, "NvimTreeCursorLine", { bg = c.raised })
              end

              local function statusline()
                local ok, lualine = pcall(require, "lualine")
                if not ok then return end
                local c = current
                local function mode(bg)
                  return {
                    a = { fg = c.ink, bg = bg, gui = "bold" },
                    b = { fg = c.white, bg = "NONE" },
                    c = { fg = c.green, bg = "NONE" },
                  }
                end
                local quiet = { fg = c.grey, bg = "NONE" }
                -- Everything else stays as statusline.lualine has it.
                local config = lualine.get_config()
                config.options.theme = {
                  normal = mode(c.purple),
                  insert = mode(c.green),
                  visual = mode(c.cyan),
                  replace = mode(c.red),
                  command = mode(c.yellow),
                  inactive = { a = quiet, b = quiet, c = quiet },
                }
                lualine.setup(config)
              end

              local group = vim.api.nvim_create_augroup("HalfmoonColours", { clear = true })
              vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = tree })
              vim.api.nvim_create_autocmd("FileType", { group = group, pattern = "NvimTree", callback = tree })
              -- By then lualine is there, whatever the order of the plugins.
              vim.api.nvim_create_autocmd("VimEnter", { group = group, callback = function() pcall(statusline) end })

              theme(current)

              -- Looks at the file once a second, and repaints when it changed.
              local watch = vim.uv.new_fs_poll()
              if watch then
                _G.halfmoon_watch = watch
                watch:start(file, 1000, vim.schedule_wrap(function(err)
                  if err then return end
                  local new = colours()
                  if vim.deep_equal(new, current) then return end
                  current = new
                  theme(current)
                  pcall(statusline)
                  -- Kitty reads its settings again too, which can undo the bigger letters.
                  vim.defer_fn(function()
                    pcall(vim.api.nvim_exec_autocmds, "VimEnter", { group = "KittyNvimFontSize" })
                  end, 1500)
                end))
              end
              end
                        '';
                    };
                    nvim-dap = {
                        package = pkgs.vimPlugins.nvim-dap;
                    };
                    nvim-tree = {
                        package = pkgs.vimPlugins.nvim-tree-lua;
                        setup = ''
            require('nvim-tree').setup({
              view = {
                  width = 32,
                  side = "left",
                  signcolumn = "yes",
                },

                renderer = {
                  root_folder_label = false,
                  group_empty = true,
                  indent_width = 2,

                  indent_markers = {
                    enable = true,
                    inline_arrows = true,
                    icons = {
                      corner = "└",
                      edge = "│",
                      item = "│",
                      bottom = "─",
                      none = " ",
                    },
                  },

                  icons = {
                    padding = {
                      icon = " ",
                      folder_arrow = " ",
                    },
                    show = {
                      file = true,
                      folder = true,
                      folder_arrow = true,
                      git = true,
                    },
                    glyphs = {
                      folder = {
                        arrow_closed = "›",
                        arrow_open = "⌄",
                        default = "",
                        open = "",
                        empty = "",
                        empty_open = "",
                      },
                    },
                  },
                },

                filters = {
                  dotfiles = false,
                },

                git = {
                  enable = true,
                  show_on_dirs = true,
                },
            })'';
                    };
                    nvim-treesitter-parsers-qmljs = {
                        package = pkgs.vimPlugins.nvim-treesitter-parsers.qmljs;
                        setup = "vim.lsp.config['qmlls'] = {cmd = {'qmlls', '-E'}}";
                    };
                    nvim-treesitter-parsers-yaml = {
                        package = pkgs.vimPlugins.nvim-treesitter-parsers.yaml;
                    };
                    nvim-toggle-term = {
                        package = pkgs.vimPlugins.toggleterm-nvim;
                        setup = "require('toggleterm').setup{}";
                    };
                    vim-godot = {
                        package = pkgs.vimPlugins.vim-godot;
                    };
                    tiny-inline-diagnostic = {
                        package = pkgs.vimPlugins.tiny-inline-diagnostic-nvim;
                        setup = "require('tiny-inline-diagnostic').setup() vim.diagnostic.config({virtual_text = false})";
                    };
                    snacks = {
                        package = pkgs.vimPlugins.snacks-nvim;
                        setup = "require('snacks').setup({terminal = {enabled = true}, input = {enable = true}, picker = {enable = true}})";
                    };
                    nvim-web-devicons = {
                        package = pkgs.vimPlugins.nvim-web-devicons;
                    };
                    noice = {
                        package = pkgs.vimPlugins.noice-nvim;
                        setup = "require('noice').setup({
              presets = {
                bottom_search = false, -- use a classic bottom cmdline for search
                command_palette = false, -- position the cmdline and popupmenu together
                long_message_to_split = true, -- long messages will be sent to a split
                inc_rename = false, -- enables an input dialog for inc-rename.nvim
                lsp_doc_border = true,
              },
              lsp = {
                override = {
                  ['vim.lsp.util.convert_input_to_markdown_lines'] = true,
                  ['vim.lsp.util.stylize_markdown'] = true,
                  ['cmp.entry.get_documentation'] = true, -- Integrates docs cleanly with completion popups
                },
                hover = { 
                  enabled = true,
                  silent = false,
                  opts = {
                    focusable = true,
                    win_options = {
                      winblend = 0,
                    },
                  },
                },
                signature = { enabled = true },
              },
              routes = {
                {
                  filter = {
                    event = 'notify',
                    find = 'No information available',
                  },
                  opts = { skip = true },
                },
              },
            })";
                    };
                    trouble = {
                        package = pkgs.vimPlugins.trouble-nvim;
                        setup = ''
              require("trouble").setup({})
              vim.keymap.set("n", "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", { desc = "Project Diagnostics (Trouble)" })
              vim.keymap.set("n", "<leader>xd", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", { desc = "Buffer Diagnostics (Trouble)" })
                        '';
                    };
                    bufferline = {
                        package = pkgs.vimPlugins.bufferline-nvim;
                        setup = ''
              require("bufferline").setup({
                options = {
                  mode = "buffers",
                  diagnostics = "nvim_lsp", -- Show error counts on tabs
                  show_buffer_close_icons = true,
                  show_close_icon = false,
                  buffer_close_icon = "x",
                  close_command = "bdelete %d",
                  close_icon = "x",
                  indicator = {
                    style = "icon",
                    icon = " ",
                  },
                  left_trunc_marker = "",
                  modified_icon = "●",
                  offsets = { { filetype = "NvimTree", text = "╭─ EXPLORER ─╮", text_align = "center" } },
                  right_mouse_command = "bdelete! %d",
                  right_trunc_marker = "",
                  show_close_icon = false,
                  show_tab_indicators = true,
                },
                highlights = {
                  fill = {
                      fg = { attribute = "fg", highlight = "Normal" },
                      bg = { attribute = "#1e1f22", highlight = "StatusLineNC" },
                  },
                  background = {
                      fg = { attribute = "fg", highlight = "Normal" },
                      bg = { attribute = "#1e1f22", highlight = "StatusLine" },
                  },
                  buffer_visible = {
                      fg = { attribute = "fg", highlight = "Normal" },
                      bg = { attribute = "#1e1f22", highlight = "Normal" },
                  },
                  buffer_selected = {
                      fg = { attribute = "fg", highlight = "Normal" },
                      bg = { attribute = "#1e1f22", highlight = "Normal" },
                  },
                  separator = {
                      fg = { attribute = "#1e1f22", highlight = "Normal" },
                      bg = { attribute = "#1e1f22", highlight = "StatusLine" },
                  },
                  separator_selected = {
                      fg = { attribute = "fg", highlight = "Special" },
                      bg = { attribute = "#1e1f22", highlight = "Normal" },
                  },
                  separator_visible = {
                      fg = { attribute = "fg", highlight = "Normal" },
                      bg = { attribute = "#1e1f22", highlight = "StatusLineNC" },
                  },
                  close_button = {
                      fg = { attribute = "fg", highlight = "Normal" },
                      bg = { attribute = "#1e1f22", highlight = "StatusLine" },
                  },
                  close_button_selected = {
                      fg = { attribute = "fg", highlight = "Normal" },
                      bg = { attribute = "#1e1f22", highlight = "Normal" },
                  },
                  close_button_visible = {
                      fg = { attribute = "fg", highlight = "Normal" },
                      bg = { attribute = "#1e1f22", highlight = "Normal" },
                  },
                },
              })
                        '';
                    };
                    gitsigns = {
                        package = pkgs.vimPlugins.gitsigns-nvim;
                        setup = ''
              require('gitsigns').setup({
                current_line_blame = true, 
                signcolumn = true,          -- Keep gutter indicators active
              })
                        '';
                    };
                    autopairs = {
                        package = pkgs.vimPlugins.nvim-autopairs;
                        setup = ''
              require("nvim-autopairs").setup({
                check_ts = true, -- Integrates with Treesitter to handle language edge cases
              })
                        '';
                    };
                    indent-blankline = {
                        package = pkgs.vimPlugins.indent-blankline-nvim;
                        setup = ''
            -- ibl is the modern namespace for indent-blankline v3
                require("ibl").setup({
                scope = { enabled = true }, -- Dynamically highlights your active code block
              })
                        '';
                    };
                    neoscroll = {
                        package = pkgs.vimPlugins.neoscroll-nvim;
                        setup = ''
              require('neoscroll').setup({
            -- Use the plugin's default smooth bindings (<C-u>, <C-d>, <C-b>, <C-f>, etc.)
              mappings = { '<C-u>', '<C-d>', '<C-b>', '<C-f>', '<C-y>', '<C-e>', 'zt', 'zz', 'zb' },
              hide_cursor = true,          -- Hide cursor while scrolling for a cleaner look
              stop_eof = true,             -- Stop scrolling at the end of file
              respect_scrolloff = false,   -- Stop scrolling when the cursor hits scrolloff margin
              cursor_scrolls_alone = true, -- The cursor will keep scrolling when the window can't scroll
            })
                        '';
                    };

                };

                luaConfigRC = {
                    kitty-font-size = ''
              local group = vim.api.nvim_create_augroup(
                "KittyNvimFontSize",
                { clear = true }
              )

              local function set_font_size(size)
                vim.fn.jobstart({
                  "kitten", "@", "set-font-size", tostring(size),
                }, { detach = true })
              end

              vim.api.nvim_create_autocmd("VimEnter", {
                group = group,
                callback = function()
                  set_font_size(20)
                end,
              })

              vim.api.nvim_create_autocmd("VimLeave", {
                group = group,
                callback = function()
                  set_font_size(0)
                end,
              })
                    '';

                    kitty-background = ''
            local group = vim.api.nvim_create_augroup(
              "KittyNvimBackground",
              { clear = true }
            )

            local function sync_terminal_background()
              local normal = vim.api.nvim_get_hl(0, {
                name = "Normal",
                link = false,
              })

              if normal.bg == nil then
                return
              end

              io.stdout:write(
                ("\027]11;#%06x\027\\"):format(normal.bg)
              )
              io.stdout:flush()
            end

            vim.api.nvim_create_autocmd(
              { "UIEnter", "ColorScheme" },
              {
                group = group,
                callback = sync_terminal_background,
              }
            )

            vim.api.nvim_create_autocmd({"VimLeave", "VimSuspend"}, 
            {
              group = group,
              callback = function()
                io.stdout:write("\027]110\007\027]111\007")
                io.stdout:flush()
              end,
            })
                    '';
                };        

                startPlugins = ["plenary-nvim" pkgs.vimPlugins.nvim-dap pkgs.vimPlugins.nvim-tree-lua pkgs.vimPlugins.nvim-treesitter-parsers.qmljs pkgs.vimPlugins.toggleterm-nvim pkgs.vimPlugins.vim-godot pkgs.vimPlugins.tiny-inline-diagnostic-nvim pkgs.vimPlugins.snacks-nvim pkgs.vimPlugins.noice-nvim pkgs.vimPlugins.neoscroll-nvim pkgs.vimPlugins.nvim-treesitter-parsers.yaml];
            };
        };
    };
}
