.PHONY: setup
setup: 
	@echo	"--------------------Start setup--------------------"
	@./setup.sh
	@echo "--------------------Finished Successfully.--------------------"

.PHONY: sync-vscode
sync-vscode:
	@echo "------------------Start Sync VSCode Extensions.-----------------"
	@cd vscode/ && ./sync.sh --dump
	@echo "--------------------Finished Successfully.--------------------"

# 足りないものだけを入れ、入っているものは更新しない（setup.sh を何度流しても更新で時間がかからないように）。
# 更新は make brew-upgrade で行う。入っていて Brewfile に無いものは消さない
BUNDLE_FLAGS ?= --no-upgrade

# 共通の Brewfile だけを入れる
.PHONY: brew-bundle
brew-bundle:
	brew bundle $(BUNDLE_FLAGS) --file=$(CURDIR)/Brewfile

# 共通＋仕事用。社名が分かる tap などは git 管理外の Brewfile.local に置き、あれば入れる
.PHONY: brew-bundle-work
brew-bundle-work: brew-bundle brew-bundle-work-only

# 仕事用だけ。setup.sh が共通の失敗と分けて流すために使う
.PHONY: brew-bundle-work-only
brew-bundle-work-only:
	brew bundle $(BUNDLE_FLAGS) --file=$(CURDIR)/Brewfile.work
	@if [ -f $(CURDIR)/Brewfile.local ]; then brew bundle $(BUNDLE_FLAGS) --file=$(CURDIR)/Brewfile.local; fi

# Brewfile のものを更新する。~/.config/dotfiles/profile が work なら仕事用も
.PHONY: brew-upgrade
brew-upgrade:
	@if [ "$$(cat $(HOME)/.config/dotfiles/profile 2>/dev/null)" = work ]; then \
		$(MAKE) brew-bundle-work BUNDLE_FLAGS=--upgrade; \
	else \
		$(MAKE) brew-bundle BUNDLE_FLAGS=--upgrade; \
	fi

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

# setup.sh で済ませられず、手作業が残っているものだけを一覧で出す（何も残っていなければ「完了」）。終了コードは常に 0
.PHONY: doctor
doctor:
	@./scripts/doctor.sh

.PHONY: check-private
check-private:
	@./scripts/check-private-words.sh

# .PHONY: shellcheck
# shellcheck:
# 	shellcheck ./vscode/*.sh ./zsh/.zprofile ./zsh/.zshenv .zshrc
