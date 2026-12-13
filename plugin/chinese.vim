vim9script
##### 命令定義 #####

#====   單鍵   ====#

# 查中文字義、英詞中文譯詞、連結 URL 網頁。
nmap K <scriptcmd>GetWordDefine()<cr>
# 選取字串查大語言模型
vmap K y:Q <c-r>"<cr>

# 字元切換
nmap ~ <scriptcmd>SwitchChar()<cr>

# 顯示行事曆
map <F9> <cmd>Agenda<cr>

#====   雙鍵   ====#
#
# 至光標詞
nmap gK <cmd>GotoKeyword<cr>

# 編輯光標詞
nmap cK <cmd>ChangeDate<cr>

# 搜尋檔案
map <leader>f <cmd>Leaderf file --popup .<cr>

# 搜尋緩衝
map <leader>b <cmd>Leaderf buffer --popup<cr>

# 查找內容
map <leader>c <cmd>Leaderf bufTag --popup<cr>

# 搜尋最近檔案
map <leader>r <cmd>Leaderf mru --popup<cr>

# 搜尋錯誤位置
map <leader>q <cmd>Leaderf quickfix  --popup<cr>

# 最大化視窗
map <leader>o <c-w><c-o><cr> 

map <leader>w <c-w>w

# 複製選取行至剪貼簿
map <leader>y "*yy

# 貼上剪貼簿資料
map <leader>p "*p

#====   參鍵   ====#

#====   多鍵   ====#
#
# 替換之後出現選取字串
vmap <leader>s y:.,$s/<c-r>"/

# 複製選取字串至剪貼簿
vmap <leader>y "*y

# / 擴充搜尋選取項目
vnoremap / y/<c-r>"<cr>

command! YankLastMessages :let @1=execute('1messages')
command! -nargs=+ GTrans :call popup_atcursor(py3eval("翻譯('<args>')"), {})
vmap T y:GTrans <c-r>"<cr>
# command! -nargs=+ Def :call chinese#query('<args>')

# 諮詢
def Query(question: string)
    b:question = question
    py3 << EOF
from zhongwen.文 import 查萌典
from zhongwen.智 import 詢問
import vim
問題 = vim.eval("b:question")
if len(問題)==1:
    rs = 查萌典(問題)
elif 問題[0]=="問" or len(問題) > 30:
    rs = 詢問(問題, 不輸出回答=True).splitlines()
elif 問題[0]=="搜" or len(問題) < 30:
    c = f"AsyncRun cmd.exe /c start https://www.google.com/search?q={問題}"
    vim.command(c)
    rs = None
EOF
    var rs = py3eval("rs")
    if type(rs) != v:t_none
        @* = join(rs, "\n") # 結果複製至剪貼簿
        popup_clear(1)
        var opts: dict<any> = {
            'title': b:question .. '【ctrl-j/k 捲動上/下，ctrl-q 關閉】'
        }
        call popup_create(py3eval("rs"), opts)
    endif
enddef
command! -nargs=1 Q call <sid>Query(<q-args>)

def Google(query: string)
    var command = $":AsyncRun cmd.exe /c start https://www.google.com/search?q={query}"
    execute command
enddef

##### 命令函數定義 #####

# ~ 字元切換
def SwitchChar()
    var word = expand('<cword>')

    if word ==# 'True'
        execute 'normal! ciwFalse'
    elseif word ==# 'False'
        execute 'normal! ciwTrue'
    else
        if !has('python3')
            echoerr 'Vim 未支援 Python3'
            return
        endif

        var line = getline('.')
        var idx = charcol('.') - 1

        if idx < 0 || idx >= strchars(line)
            return
        endif

        var c = strcharpart(line, idx, 1)

        py3 from zhongwen.文 import 字元切換

        var sc = py3eval('字元切換(' .. json_encode(c) .. ')')

        if type(sc) != v:t_string || sc ==# c
            return
        endif

        var newline = strcharpart(line, 0, idx)
                    .. sc
                    .. strcharpart(line, idx + 1)

        setline('.', newline)
    endif
enddef

def QueryJapaneseWord(): string
    var result: dict<any>

    try
        result = py3eval(
            "__import__('zhongwen.日文', fromlist=['查游標日文詞'])"
            .. ".查游標日文詞("
            .. "__import__('vim').current.line, "
            .. "int(__import__('vim').eval('charcol(\".\")')) - 1"
            .. ")"
        )
    catch
        echohl ErrorMsg
        echom '日文查詢失敗：' .. v:exception
        echohl None
        return ''
    endtry

    if empty(result)
        return ''
    endif

    var msg = printf('%s【%s】%s',
        result['詞彙'],
        result['假名'],
        result['詞性'])

    if has_key(result, '字義') && !empty(result['字義'])
        msg ..= "\n" .. result['字義']
    endif

    return msg
enddef

# K -> 查中、英、日詞字義、中文譯詞、連結 URL 網頁、連結本地檔案路徑。
def GetWordDefine()
    var line = getline('.')
    var char = strcharpart(line, charcol('.') - 1, 1)

    # 1. 日文優先
    # 避免單純漢字被誤判為日文
    if line =~# '[ぁ-んァ-ヶー]'
        var jp = QueryJapaneseWord()

        if !empty(jp)
            popup_clear(1)
            popup_atcursor(split(jp, "\n", 1), {})
            @+ = jp
            return
        endif
    endif

    # 2. 保留原有功能
    py3 from zhongwen.文 import geturl, 翻譯, 查萌典, 取路徑
    py3 import vim
    py3 import os

    var WORD = expand('<cWORD>')
    var word = expand('<cword>')
    var res = word

    # 本地路徑
    var PATH = py3eval(
        "next((m.group(0) for m in 取路徑(vim.current.line)), '')"
    )

    if !empty(PATH)
        py3eval('os.startfile(' .. string(PATH) .. ')')
        echo PATH
        @+ = PATH
        return
    endif

    WORD = substitute(WORD, '"', '', 'g')
    WORD = substitute(WORD, "'", '', 'g')

    # URL
    if WORD =~# '^\S\+://'
        res = py3eval('geturl(' .. string(WORD) .. ')')
        execute '!start ' .. shellescape(res)

    # 英文
    elseif word =~# '^[A-Za-z]\+$'
        res = py3eval('翻譯(' .. string(word) .. ')')
        popup_clear(1)
        popup_atcursor(res, {})

    # 中文
    elseif char =~# '[\u3400-\u4DBF\u4E00-\u9FFF\uF900-\uFAFF]'
        res = py3eval('查萌典(' .. string(char) .. ')')
        popup_clear(1)
        popup_atcursor(res, {})
    endif

    if type(res) == v:t_list
        res = join(res, "\n")
    endif

    @+ = res
enddef

nnoremap K <ScriptCmd>GetWordDefine()<CR>

def QueryKeyword(keyword: string)
    execute $"AsyncRun py -m zhongwen.智 -k {keyword}"
enddef
command! -nargs=1 K call <sid>QueryKeyword(<q-args>)

def CopyMessageHistory(count: number = 10)
    # 執行 :messages 命令並將其輸出捕獲到一個新的暫存器 (register) 'a' 中
    # 命令 :redir @a 會將所有後續的輸出重定向到暫存器 'a'
    # 'silent' 確保這個過程不會在螢幕上閃爍輸出
    silent execute 'redir @a | messages | redir END'

    # 取得暫存器 'a' 的內容，它是一個包含多行訊息的字串
    var full_history: string = getreg('a')

    # 將字串按行分割成列表 (List)
    var history_lines: list<string> = split(full_history, "\n")

    # 移除首行 (通常是訊息歷史記錄的標題)
    var lines_to_copy: list<string> = history_lines[1 : -1]

    # 計算要複製的起始行號，確保不會超過總行數
    var start_index: number = len(lines_to_copy) - count
    if start_index < 0
        start_index = 0
    endif

    # 擷取最後 N 條訊息
    var last_n_messages: list<string> = lines_to_copy[start_index : -1]

    # 將這些訊息重新合併成一個字串，並設定到系統剪貼簿 (register '+')
    call setreg('+', join(last_n_messages, "\n"))
enddef
command! CopyMessages call <sid>CopyMessageHistory()

def ExpandFCommand()
    py3 <<EOS
import vim, string
def 首碼搜尋命令(char):
    from zhongwen.文 import 首碼搜尋表示式
    import vim
    return 首碼搜尋表示式(char, ''.join(vim.current.buffer))

'語義與原本 fx 相同'
def cmdstr(mapmode, direction, char):
    f = 'f' if direction == "/" else "F"
    d = direction
    if mapmode == 'normal':
        return f'nn <expr> {f}{c} "{d}" .. py3eval("首碼搜尋命令(\'{c}\')") .. "<CR>:set hls<CR>"'
    if mapmode == 'operator-pending':
        return f'ono <expr> {f}{c} "{d}" .. py3eval("首碼搜尋命令(\'{c}\')") .. "\\\\@<=.<CR>:set hls<CR>"'
for c in string.ascii_lowercase:
    vim.command(cmdstr('normal', "/", c))
    vim.command(cmdstr('operator-pending', "/", c))
    vim.command(cmdstr('normal', "?", c))
    vim.command(cmdstr('operator-pending', "?", c))
EOS
enddef

# 取得使用者 vimfiles 目錄
def! g:GetUserVimfiles(): string
    # runtimepath 係逗號分隔路徑字串，列表首元素即使用者目錄。
    return split(&runtimepath, ',')[0]->substitute('/', '\\', 'g')
enddef

##### 選項設定 #####
set bufhidden=hide # 隱藏 Buffer 時不卸載，以保留狀態(如折疊資訊)。
set guifont=Microsoft_YaHei_Mono:h16 # 中文字型

# 提升效能
set nobackup # 不產製備份檔
set noswapfile # 不創建臨時交換文件
set nowritebackup # 编輯不需要備份文件
set noundofile # 不創建撤銷文件
set showtabline=0 # 不顯示分頁欄

# 精簡介面
set guioptions-=m 
set guioptions-=T 
set guioptions-=r 
set shortmess+=c # 下方不顯示提示
set encoding=utf8
set expandtab
set tabstop=4
set shiftwidth=4
set backspace=indent,eol,start  # 插入模式倒退鍵能向後刪除
set ruler

colorscheme koehler
filetype on 
syntax enable

# f 搜尋擴充
autocmd InsertEnter * set nohlsearch
autocmd CursorHold * set nohlsearch
hi Search guibg=Red 

ExpandFCommand()

def SumPrices()
    # SumPrices 命令，加總選取文字內所有金額，並將加總結果存入 p 暫存器，p 係意指 price。
    execute 'normal! gv"zy'
    python3 << EOF
from zhongwen.文 import 加總文內金額
selected_text = vim.eval('@z')
result_text = f"加總金額為{加總文內金額(selected_text)}元"
vim.command(f"call setreg('p', {repr(result_text)})")
vim.command(f"echom {repr(result_text)}")
EOF
enddef
command! -range SumPrices SumPrices()

def GotoKeyword()
    # 至光標詞指定之位置
    py3 << EOS
from zhongwen.文 import 辨詞
import vim
光標位置 = int(vim.eval("charcol('.')"))
詞 = 辨詞(vim.current.line, 光標位置)
if 詞['類'] == 'URL':
    url = 詞["詞"]
    vim.command(f':!start {url}')
    vim.command(f':echom "至 {url}"')
EOS
enddef 
command! GotoKeyword GotoKeyword()


var jp_fast_enabled = false

def ToggleJpFastMode()
  if !jp_fast_enabled
    # 渲染優化
    if has('directx')
      set renderoptions=type:directx
    endif
    set lazyredraw

    # 畫面與折行優化
    setlocal nocursorline
    setlocal nocursorcolumn
    setlocal nowrap
    setlocal synmaxcol=200
    syntax off

    # 【新增】解決在檔案後段 o/O 新增行卡頓的關鍵設定
    setlocal foldmethod=manual   # 強制手動摺疊，避免輸入換行時重算全檔摺疊
    setlocal nofoldenable
    setlocal noswapfile          # 停用 swap 寫入，避免大檔 I/O 延遲
    setlocal noundofile          # 停用持久性 undo 檔寫入
    setlocal complete=.          # 限制內建補全只掃描「當前緩衝區」，且不掃描 include 檔
    setlocal indentexpr=         # 停用智慧縮排計算（日文純文字不需要程式縮排）
    setlocal autoindent          # 僅保留最基本的自動縮排
    setlocal formatoptions=      # 停用自動排版斷行（輸入換行時極耗效能）

    jp_fast_enabled = true
    echomsg "已開啟：日文大檔極速編輯模式"
  else
    # 還原設定
    set nolazyredraw
    setlocal cursorline
    setlocal wrap
    setlocal synmaxcol=3000
    setlocal foldenable
    setlocal swapfile
    setlocal complete&
    setlocal indentexpr&
    setlocal formatoptions&
    syntax on

    jp_fast_enabled = false
    echomsg "已關閉：日文大檔極速編輯模式"
  endif
enddef

command! JpFastMode ToggleJpFastMode()

