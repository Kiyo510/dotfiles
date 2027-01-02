#!/usr/bin/env python3
"""ultimateframedata.com（UFD）をマスタに、キャラの技を 上B・横強 などの用語で一覧にする。

使い方: movelist.py <キャラ> [--gain 増えた％] [--refresh]
  --gain     当たったときに増えた％から候補を絞る（1 対 1 の 1.2 倍と、新鮮な技の 1.05 倍で逆算）
  --refresh  手元の控えを使わず、UFD から取り直す
取ったページは ~/.cache/smash-vod-review/ufd/ に控える。UFD のデータなので、リポジトリには入れない。
"""
import argparse
import html
import pathlib
import re
import sys
import urllib.error
import urllib.request

URL = "https://ultimateframedata.com/"
CACHE = pathlib.Path.home() / ".cache/smash-vod-review/ufd"

# UFD のパス: 表記（1 つ目をデータとページで使い、2 つ目からは引くときの別名）
FIGHTERS = {
    "mario": "マリオ", "donkey_kong": "ドンキー ドンキーコング", "link": "リンク", "samus": "サムス",
    "dark_samus": "ダークサムス", "yoshi": "ヨッシー", "kirby": "カービィ", "fox": "フォックス",
    "pikachu": "ピカチュウ", "luigi": "ルイージ", "ness": "ネス", "captain_falcon": "ファルコン キャプテン・ファルコン",
    "jigglypuff": "プリン", "peach": "ピーチ", "daisy": "デイジー", "bowser": "クッパ", "ice_climbers": "アイスクライマー",
    "sheik": "シーク", "zelda": "ゼルダ", "dr_mario": "ドクターマリオ ドクマリ", "pichu": "ピチュー", "falco": "ファルコ",
    "marth": "マルス", "lucina": "ルキナ", "young_link": "こどもリンク", "ganondorf": "ガノンドロフ ガノン",
    "mewtwo": "ミュウツー", "roy": "ロイ", "chrom": "クロム", "mr_game_and_watch": "G&W Mr.ゲーム&ウォッチ ゲムヲ",
    "meta_knight": "メタナイト", "pit": "ピット", "dark_pit": "ブラックピット", "zero_suit_samus": "ゼロスーツサムス ゼロサム",
    "wario": "ワリオ", "snake": "スネーク", "ike": "アイク", "pt_squirtle": "ゼニガメ", "pt_ivysaur": "フシギソウ",
    "pt_charizard": "リザードン", "diddy_kong": "ディディー ディディーコング", "lucas": "リュカ", "sonic": "ソニック",
    "king_dedede": "デデデ", "olimar": "ピクミン&オリマー オリマー ピクオリ", "lucario": "ルカリオ", "rob": "ロボット",
    "toon_link": "トゥーンリンク", "wolf": "ウルフ", "villager": "むらびと", "mega_man": "ロックマン",
    "wii_fit_trainer": "Wii_Fit_トレーナー", "rosalina_and_luma": "ロゼッタ&チコ ロゼッタ", "little_mac": "リトル・マック",
    "greninja": "ゲッコウガ", "mii_brawler": "Mii_格闘 Mii_格闘タイプ", "mii_swordfighter": "Mii_剣術 Mii_剣術タイプ",
    "mii_gunner": "Mii_射撃 Mii_射撃タイプ", "palutena": "パルテナ", "pac_man": "パックマン", "robin": "ルフレ",
    "shulk": "シュルク", "bowser_jr": "クッパJr. クッパジュニア コクッパ ルドウィッグ イギー ウェンディ モートン ラリー レミー ロイ（コクッパ）",
    "duck_hunt": "ダックハント", "ryu": "リュウ", "ken": "ケン", "cloud": "クラウド", "corrin": "カムイ",
    "bayonetta": "ベヨネッタ", "inkling": "インクリング", "ridley": "リドリー", "simon": "シモン", "richter": "リヒター",
    "king_k_rool": "キングクルール", "isabelle": "しずえ", "incineroar": "ガオガエン", "piranha_plant": "パックンフラワー",
    "joker": "ジョーカー", "hero": "勇者", "banjo_and_kazooie": "バンジョー&カズーイ バンカズ", "terry": "テリー",
    "byleth": "ベレス ベレト", "minmin": "ミェンミェン", "steve": "スティーブ アレックス", "sephiroth": "セフィロス",
    "pyra": "ホムラ", "mythra": "ヒカリ", "kazuya": "カズヤ", "sora": "ソラ",
}
NAMES = {name.replace("_", " "): slug for slug, names in FIGHTERS.items() for name in names.split()}

SPECIALS = {"Neutral": "NB", "Side": "横B", "Forward": "横B", "Back": "横B", "Up": "上B", "Down": "下B"}
# UFD の技名の書き出し → 用語。上から順に当てる
RULES = [
    (r"Rapid Jab|Jab|Flash Punch Combo|Whip Dangle", "弱"), (r"(Double )?Dash Attack", "DA"),
    (r"(Forward|Back) Tilt|FTilt", "横強"), (r"Up(-Back|-Forward)? Tilt", "上強"),
    (r"(\*Crouching\* )?Down(-Back|-Forward)? Tilt", "下強"),
    (r"Forward Smash", "横スマ"), (r"Up Smash", "上スマ"), (r"Down Smash", "下スマ"),
    (r"Neutral Air(?! Dodge)", "空N"), (r"(Sword )?Forward Air", "空前"), (r"(Sword )?Back Air", "空後"),
    (r"Up Air", "空上"), (r"Down Air", "空下"), (r"Z Air", "空中ワイヤー"),
    (r"Pummel", "つかみ攻撃"), (r"(Cargo )?Forward Throw", "前投げ"), (r"(Cargo )?Backward Throw", "後投げ"),
    (r"(Cargo )?Up Throw", "上投げ"), (r"(Cargo )?Down Throw", "下投げ"),
    (r"(Dash |Pivot )?Grab|(Purple|Red/Blue/Yellow|White) Grabs", "つかみ"),
    (r"Spot Dodge ATTACK", "その場回避攻撃"), (r"Down Taunt|Demon's Wrath", "アピール"),
    # 必殺ワザの欄にあるが、B の入力ではないもの
    (r"Power Geyser|Buster Wolf", "超必殺ワザ"), (r"Footstool Attack", "踏みつけ"), (r"Thrown Items", "アイテム投げ"),
    (r"(HELD )?(Nata Otoshi|Oosoto Mawashi) Geri|Gates of Hell", "コマンド技"),
    (r"Demon God Fist|Dragon Uppercut|Electric Wind God Fist|Spinning Demon|Wind God Fist", "コマンド技"),
]
# Mii の必殺ワザは UFD に入力が書かれていない。ssbwiki.com の技表で確かめた
MII = {
    "NB": "Shot Put|Flashing Mach Punch|Exploding Side Kick|Gale Strike|Shuriken of Light|Blurring Blade|Charge Blast|Laser Blaze|Grenade Launch",
    "横B": "Onslaught|Burning Dropkick|Suplex|Airborne Assault|Gale Stab|Chakram|Flame Pillar|Stealth Burst|Gunner Miss",
    "上B": "Soaring Axe Kick|Helicopter Kick|Thrust Uppercut|Stone Scabbard|Skyward Slash Dash|Hero's Spin|Lunar Launch|Cannon Jump Kick|Arm Rocket",
    "下B": "Head-On Assault|Feint Jump|Counter Throw|Blade Counter|Reversal Slash|Power Thrust|Echo Reflector|Bomb Drop|Absorbing Vortex",
}
# データの move に書ける用語。UFD に無い 起き上がり攻撃・ガケのぼり攻撃・最後の切りふだ も足す
TERMS = list(dict.fromkeys([*(t for _, t in RULES), *SPECIALS.values(), "起き上がり攻撃", "ガケのぼり攻撃", "最後の切りふだ"]))


def find(name: str) -> str | None:
    key = name.replace("＆", "&").replace("　", " ").strip()
    return key if key in FIGHTERS else NAMES.get(key)


def load(slug: str, refresh: bool = False) -> str:
    cached = CACHE / f"{slug}.html"
    if cached.exists() and not refresh:
        return cached.read_text()
    request = urllib.request.Request(URL + slug, headers={"User-Agent": "Mozilla/5.0 (smash-vod-review)"})
    text = urllib.request.urlopen(request, timeout=30).read().decode("utf-8", "replace")
    if 'class="movename"' not in text:
        raise ValueError(f"{URL}{slug} に技の表がない（ページの作りが変わった可能性）")
    CACHE.mkdir(parents=True, exist_ok=True)
    cached.write_text(text)
    return text


def clean(text: str) -> str:
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", "", text))).strip()


def parse(page: str, slug: str) -> list[dict]:
    """技ごとに {term, name, startup, active, total, damage, notes} を返す。用語に直せない行は term が None。"""
    moves, category, special = [], "", None
    for part in re.split(r'(?=<h2)|(?=<div class="movecontainer)', page):
        if heading := re.match(r"<h2[^>]*>(.*?)</h2>", part, re.S):
            category = clean(heading[1])
        field = lambda key: clean(m[1]) if (m := re.search(rf'class="{key}">(.*?)</div>', part, re.S)) else ""
        name = field("movename")
        if not name or "Misc" in category or ("Dodges" in category and "ATTACK" not in name):
            continue
        if prefix := re.match(r"(Neutral|Side|Forward|Back|Up|Down) B\b", name):
            term = special = SPECIALS[prefix[1]]
        elif rule := next((t for pattern, t in RULES if re.match(pattern, name)), None):
            term = rule
        elif "Special" not in category:
            term = None
        elif slug.startswith("mii_"):
            term = next((t for t, names in MII.items() if re.match(names, name)), None)
        elif slug == "steve" and special is None:
            term = "NB"  # 作業台は、最初の「Neutral B」の行より前に載っている
        else:
            term = special  # 溜め・追撃などの派生は、元の技のすぐ後ろに並ぶ
        moves.append({"term": term, "name": name, "startup": field("startup"), "active": field("activeframes"),
                      "total": field("totalframes"), "damage": field("basedamage"), "notes": field("notes")})
    return moves


def matches(damage: str, gain: float) -> str | None:
    """増えた％が、資料のダメージの 1.2〜1.26 倍（読み取りの誤差 0.5 を見込む）に入れば、何と合ったかを返す。

    UFD の「10.0/12.0」は、多段のこともカス当たりとの違いのこともある。合計で合ったものは多段のときだけ候補になる。
    """
    low, high = (gain - 0.5) / 1.26, (gain + 0.5) / 1.2
    spans = [tuple(sorted((float(a), float(b or a)))) for a, b in re.findall(r"(\d+(?:\.\d+)?)(?:\s*[—–-]\s*(\d+(?:\.\d+)?))?", damage)]
    if any(a <= high and b >= low for a, b in spans):
        return "値が一致"
    return "合計が一致（多段のときだけ）" if low <= sum(a for a, _ in spans) <= high else None


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("fighter")
    parser.add_argument("--gain", type=float)
    parser.add_argument("--refresh", action="store_true")
    args = parser.parse_args()
    if not (slug := find(args.fighter)):
        print(f"{args.fighter} が見つからない。使える名前: {'、'.join(NAMES)}", file=sys.stderr)
        return 1
    try:
        moves = parse(load(slug, args.refresh), slug)
    except (urllib.error.URLError, ValueError) as error:
        print(f"UFD を読めない: {error}。続けて何度も取り直さず、時間を置く", file=sys.stderr)
        return 1
    if args.gain is not None:
        moves = [{**m, "notes": f"【{hit}】{m['notes']}"} for m in moves if (hit := matches(m["damage"], args.gain))]
        moves.sort(key=lambda m: "合計" in m["notes"][:3])
    print(f"# {args.fighter} {URL}{slug}\n用語\tUFD の技名\t発生\t持続\t全体\tダメージ\t備考")
    for m in moves:
        print(m["term"] or "？", m["name"], m["startup"], m["active"], m["total"], m["damage"], m["notes"][:80], sep="\t")
    return 0


if __name__ == "__main__":
    sys.exit(main())
