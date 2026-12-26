""""""""""""""""""""
" 自定义git命令
""""""""""""""""""""

" 提供commit跳转功能
function! GitShowCommitQF(...)
	let pattern_cmt = a:0 > 0 ? a:1 : '^commit '
	let pattern_msg = '^    \+\(.\+\)'
	let pattern_dat = '^Date: *\(\d\{4\}-\d\{2\}-\d\{2\} \d\{2\}:\d\{2\}\).*'
	" 仅识别ISO日期

	let entries = []
	let has_cmt = 0
	let cmt_date = ""
	for lnum in range(1, line('$'))
		let line = getline(lnum)
		if has_cmt == 0
			if line =~ pattern_cmt
				let has_cmt = 1
			endif
			continue
		endif

		if line =~ pattern_dat
			let cmt_date = substitute(line, pattern_dat, '\1', '')
		elseif line =~ pattern_msg
			let text = cmt_date == "" ? "" : cmt_date . "||"
			let text = text . substitute(line, pattern_msg, '\1', '')
			call add(entries, {
				\ 'bufnr': bufnr('%'),
				\ 'lnum': lnum,
				\ 'text': text
				\ })
			let cmt_date = ""
			let has_cmt = 0
		endif
	endfor

	if empty(entries)
		echo "No chapters found for: " . pattern_cmt
		return
	endif

	call setloclist(0, entries, 'r')
	vertical lopen 40

	if !empty(entries)
		normal! 1
	endif
endfunction

" 自定义 Quickfix/Location 列表每行显示格式(配套使用)
function! s:GitMyQFText(info)
	" 1. 根据类型获取条目列表（手册推荐方式）
	let list_type = a:info.quickfix ? 'qflist' : 'loclist'
	let items = []
	if list_type == 'qflist'
		let items = getqflist({'id': a:info.id, 'items': 1}).items
	else
		let items = getloclist(0, {'id': a:info.id, 'items': 1}).items
	endif

	if empty(items)
		return []
	endif

	" 2. 检查所有条目是否来自同一个缓冲区（决定是否显示文件名）
	let first_buf = items[0].bufnr
	let same_buf = 1
	for item in items
		if item.bufnr != first_buf
			let same_buf = 0
			break
		endif
	endfor

	" 3. 生成 `start_idx` 到 `end_idx` 范围内的显示文本
	let start = a:info.start_idx
	let end   = a:info.end_idx
	let lines = []
	for idx in range(start - 1, end - 1)
		if idx >= len(items) | break | endif
		let entry = items[idx]
		let prefix = same_buf ? '' : fnamemodify(bufname(entry.bufnr), ':t') . '|'
		call add(lines, prefix . entry.text)
	endfor
	return lines
endfunction

" 启用自定义显示（对所有 Quickfix/Location 列表生效）
setlocal quickfixtextfunc=s:GitMyQFText

nnoremap <buffer> <silent>gO :call GitShowCommitQF()<CR>
