vim9script

setlocal nocursorline # 多文字高亮編輯行不習慣
setlocal wrap # 中文自然段較長啟用自動 wrap
setlocal expandtab      
setlocal shiftwidth=2   
setlocal softtabstop=2  
setlocal tabstop=2

# 依視窗寛度自動斷行，j k 移動以視窗行為主而非實際行
noremap <buffer> j gj
noremap <buffer> k gk
noremap <buffer> gj j
noremap <buffer> gk k

# J -> 不加空格連接下行，以符合中文無空格文法。
noremap <buffer> J gJ
noremap <buffer> gJ J

# gl -> 至連結
noremap <buffer> gl <cmd>GotoLink<cr>

# <space>e -> 顯示網頁
def ToHTML()
    w!
    AsyncRun py -m zhongwen.org -f %
enddef
map <buffer> <leader>e <scriptcmd>ToHTML()<cr>

def ToDOCX(count: number)
    w!
    var cmd = "AsyncRun py -m zhongwen.org  -w -n " .. count .. " -f %"
    execute cmd 
enddef
# :ToDOCX -> 轉成 docx 檔
command! -buffer -nargs=? ToDOCX ToDOCX(empty(<q-args>) ? 0 : str2nr(<q-args>))

# :SectionToDOCX -> 目前游標所在之節轉成 docx 檔，節包含 org 標題一之全部內容。
command! SectionToDOCX {
    var count = 0
    for line in getline(1, line('.'))
        if line =~ '^\* '
            count += 1
        endif
    endfor
    echo $"第{count}個標題"
    execute $'ToDOCX {count}'
}

def ShowTodos()
    var cmd = "AsyncRun py -m zhongwen.org -t -d " .. g:wpath
    if hostname() == 'HLAO-013'
        cmd = "AsyncRun py -m zhongwen.org -t -d " .. g:wpath .. " D:\\審計\\11_兼辦資訊"
    endif
    execute cmd
enddef
command -buffer ShowTodos ShowTodos()

def! g:PickOrgDate(): string
    py3 << EOS
from zhongwen.時 import 擇日
pick_org_date = f'{擇日():%Y-%m-%d %a}'
EOS
    return py3eval("pick_org_date")
enddef
command -buffer PickOrgDate echo PickOrgDate()
inoremap <buffer> <LocalLeader>d <c-r>=PickOrgDate()<cr>

def! g:DoPickSchduled()
  py3 << EOS
from zhongwen.時 import 擇日
pick_date = f'SCHDULED: <{擇日():%Y-%m-%d %a}>'
EOS
  var pos = getcurpos()
  var result = py3eval("pick_date")
  setline('.', strpart(getline('.'), 0, pos[2] - 1) .. result .. strpart(getline('.'), pos[2] - 1))
  # 將游標移動到插入內容之後
  cursor(pos[1], pos[2] + len(result))
enddef
command! -bar PickSchduled g:DoPickScheduled()

# 審核意見轉通知
def ToInform()
    py3 << EOF
from zhongwen.文 import 審核意見轉通知
import vim
vim.current.line = 審核意見轉通知(vim.current.line)
EOF
enddef
command! -buffer ToInform call ToInform()
