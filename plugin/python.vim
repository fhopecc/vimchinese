vim9script
set encoding=utf-8
set fileencoding=utf-8
### Python 檔案編輯相關函數及命令 ###

# 執行編輯中程式
command! ExecutePython {
    w!
    AsyncRun py %
}

# 測試編輯中腳本
def TestPython()
    w!
    py3 from zhongwen.python import find_testfile
    var testfile = py3eval($"find_testfile(r'{expand('%')}')")
    var command: string = $'AsyncRun py {testfile}'
    execute command
enddef
command! TestPython call TestPython()

# 至檔案
def GotoFile()
    py3 << EOS
from zhongwen.檔 import 取文檔位置
import vim
line = vim.eval("getline('.')")
錯誤位置 = 取文檔位置(line)
vim.command(f"e! +{錯誤位置['列']} {錯誤位置['路徑']}")
# vim.command(f"echom +{錯誤位置['列']} {錯誤位置['路徑']}")
EOS
enddef
command! GotoFile call GotoFile()

# 至物件定義檔案
def GotoDefineFile()
py3 << EOS
import vim, jedi
f = vim.eval("expand('%')")
c = '\n'.join(vim.current.buffer)
script = jedi.Script(code=c, path=f)
_, l, c, *_ = map(lambda s: int(s), vim.eval('getcursorcharpos()'))
try:
    r = script.goto(l, c, follow_imports=True)[0]
    p = r.module_path
    l = r.line
    c = r.column
    vim.command(f"e +{l} {p}")
except (IndexError, AttributeError) as e: 
    pass
EOS
enddef
command! GotoDefineFile call GotoDefineFile()

def WriteCode(req: string)
    b:req = req
    py3 << EOF
from zhongwen.碼農 import 草擬程式碼
import vim
req = vim.eval("b:req")
filetype = vim.eval("&filetype")
rs = 草擬程式碼(req, filetype).split('\n')
EOF
    var rs = py3eval("rs")
    if type(rs) != v:t_none
        @* = join(rs, "\n") # 結果複製至剪貼簿
        popup_clear(1)
        var opts: dict<any> = {
            'title': b:req .. '【ctrl-j/k 捲動上/下，ctrl-q 關閉】'
        }
        call popup_create(py3eval("rs"), opts)
    endif
enddef
command! -nargs=1 WriteCode call <sid>WriteCode(<q-args>)
