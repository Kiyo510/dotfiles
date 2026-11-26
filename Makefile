.PHONY: setup
setup: 
	@echo	"--------------------Start setup--------------------"
	@./setup.sh
	@echo "--------------------Finished Successfully.--------------------"

.PHONY: sync-vscode
sync-vscode:
	@echo "------------------Start Sync VSCode Extensions.-----------------"
	@cd vscode/ && ./sync.sh
	@echo "--------------------Finished Successfully.--------------------"

# 共通の Brewfile だけを入れる。入っていて Brewfile に無いものは消さない
.PHONY: brew-bundle
brew-bundle:
	brew bundle --file=$(CURDIR)/Brewfile

# 共通＋仕事用。社名が分かる tap などは git 管理外の Brewfile.local に置き、あれば入れる
.PHONY: brew-bundle-work
brew-bundle-work: brew-bundle
	brew bundle --file=$(CURDIR)/Brewfile.work
	@if [ -f $(CURDIR)/Brewfile.local ]; then brew bundle --file=$(CURDIR)/Brewfile.local; fi

.PHONY: deploy
deploy:
	@echo "---------------Start setting dotfiles symbolic link.---------------"
	@./link.sh
	@echo "---------------Finished Successfully.---------------"

.PHONY: deploy-dry-run
deploy-dry-run:
	@./link.sh --dry-run

# ~/.claude/settings.json を claude/settings.base.json と ~/.claude/settings.company.json（ローカル）のマージで生成する。
# /config などで settings.json を直接変えていると上書きで消えるので、先に claude-settings-diff で確かめる
.PHONY: claude-settings
claude-settings:
	@./scripts/claude-settings.sh

.PHONY: claude-settings-diff
claude-settings-diff:
	@./scripts/claude-settings.sh --diff

.PHONY: check-private
check-private:
	@./scripts/check-private-words.sh

# .PHONY: shellcheck
# shellcheck:
# 	shellcheck ./vscode/*.sh ./zsh/.zprofile ./zsh/.zshenv .zshrc
