zinit snippet PZT::modules/helper/init.zsh

# oh-my-zshのセットアップ
# git.zsh の非同期プロンプトを切る。今の git.zsh は、プロンプトに $(git_prompt_info) があると最初の precmd で
# lib/async_prompt.zsh の _omz_register_handler を呼ぶが、snippet で git.zsh だけを読むとその関数が無く、
# 「command not found: _omz_register_handler」になる。プロンプトは agnoster が precmd で書き換え、git_prompt_info を
# 使わないので、async_prompt.zsh を足して裏で git status を回すより、同期の版にしておく
zstyle ':omz:alpha:lib:git' async-prompt no
zinit snippet OMZL::git.zsh
zinit snippet OMZP::git
zinit cdclear -q

# プロンプトのカスタマイズ
setopt promptsubst
zinit snippet OMZT::gnzh
zinit light agnoster/agnoster-zsh-theme # <- ここで好きなテーマのGitHubリポジトリを Group/Repository で指定。

# 補完
zinit light zsh-users/zsh-autosuggestions

# シンタックスハイライト
zinit light zdharma-continuum/fast-syntax-highlighting

# Ctrl+r でコマンド履歴を検索
zinit load zdharma-continuum/history-search-multi-word
# 検索結果を降順に表示
zstyle ':history-search-multi-word' order newest
