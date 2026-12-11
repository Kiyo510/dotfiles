"""lint_extra.check の振る舞いを確かめる。python3 -m unittest discover -s tests（スキルのディレクトリで）"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))

from lint_extra import check  # noqa: E402


def rules(text: str) -> list[str]:
    return [f["rule"] for f in check(text)]


def lines_of(text: str, rule: str) -> list[int]:
    return [f["line"] for f in check(text) if f["rule"] == rule]


class DashTest(unittest.TestCase):
    def test_em_dash_is_reported_with_line(self):
        text = "一行目です。\n設定を変えた——ただし本番は別だ。\n"
        self.assertEqual(lines_of(text, "dash"), [2])

    def test_plain_text_has_no_dash(self):
        self.assertNotIn("dash", rules("設定を変えた。ただし本番は別だ。\n"))

    def test_url_hyphen_is_not_dash(self):
        self.assertNotIn("dash", rules("詳細は https://example.com/a-b-c にある。\n"))


class PredicateColonTest(unittest.TestCase):
    def test_predicate_followed_by_colon(self):
        text = "主な理由は以下の通りです：\n- 遅い\n- 高い\n"
        self.assertEqual(lines_of(text, "predicate_colon"), [1])

    def test_label_colon_is_not_predicate_colon(self):
        self.assertNotIn("predicate_colon", rules("担当: 佐藤\n期日: 12/20\n"))

    def test_space_after_fullwidth_colon(self):
        self.assertIn("colon_space", rules("結論： 来週出す。\n"))


class SlashTest(unittest.TestCase):
    def test_fullwidth_slash_in_prose(self):
        self.assertIn("slash_list", rules("設計／実装／テストを分ける。\n"))

    def test_fullwidth_slash_inside_code_is_ignored(self):
        self.assertNotIn("slash_list", rules("```\na／b\n```\n"))


class AdditiveConjunctionTest(unittest.TestCase):
    def test_three_additive_conjunctions_are_reported(self):
        text = "A を直した。また、B も直した。さらに、C を足した。なお、D は残した。\n"
        found = [f for f in check(text) if f["rule"] == "additive_conjunction"]
        self.assertEqual(len(found), 1)

    def test_two_additive_conjunctions_are_allowed(self):
        text = "A を直した。また、B も直した。なお、D は残した。しかし、E は直せない。\n"
        self.assertNotIn("additive_conjunction", rules(text))


class PhraseTest(unittest.TestCase):
    def test_conversation_continuing_closer(self):
        text = "手順は上のとおりです。環境を教えていただければ、より具体的なアドバイスができます。\n"
        self.assertIn("continue_closer", rules(text))

    def test_hope_it_helps_closer(self):
        self.assertIn("continue_closer", rules("参考になれば幸いです。\n"))

    def test_impersonal_opinion(self):
        self.assertIn("impersonal_opinion", rules("この方式が妥当と考えられます。\n"))

    def test_conclusion_declaration(self):
        self.assertIn("conclusion_declaration", rules("結論から申し上げますと、来週出します。\n"))

    def test_candor_declaration(self):
        self.assertIn("candor_declaration", rules("正直に言うと、まだ再現していない。\n"))

    def test_vague_condition(self):
        self.assertIn("vague_condition", rules("必要に応じて修正してください。\n"))

    def test_wago_nominalization(self):
        self.assertIn("wago_nominal", rules("事実の確かめが済んだ。\n"))

    def test_verb_kakuninsuru_is_not_wago_nominal(self):
        self.assertNotIn("wago_nominal", rules("事実を確かめる。値を確かめた。\n"))

    def test_quiet_failure_metaphor(self):
        self.assertIn("quiet_verb", rules("エラーを無言で握りつぶす。\n"))

    def test_phrase_in_code_block_is_ignored(self):
        self.assertNotIn("impersonal_opinion", rules("```\n妥当と考えられます\n```\n"))


class QuoteEmphasisTest(unittest.TestCase):
    def test_short_quoted_word_without_quoting_verb_is_candidate(self):
        self.assertIn("quote_emphasis", rules("この設計は「きれい」だ。\n"))

    def test_quoted_speech_is_not_candidate(self):
        self.assertNotIn("quote_emphasis", rules("佐藤さんは「来週出す」と言った。\n"))


class SentenceLengthTest(unittest.TestCase):
    def test_uniform_short_sentences_are_reported(self):
        text = "".join(f"今日は手順{i}の作業を終えて結果を記録した。" for i in range(10)) + "\n"
        found = rules(text)
        self.assertIn("uniform_sentence_length", found)
        self.assertIn("no_long_sentence", found)

    def test_varied_sentences_are_not_reported(self):
        sentences = [
            "直した。",
            "原因は、夜間の集計が前日分の会員を二重に数えていたことで、月末に会員数が増える月だけ差が大きくなり、先月は三百件ずれていた。",
            "影響は集計画面だけだ。",
            "配信の対象は別の処理で決めているので、誤って送った通知は無い。",
            "来週の月曜に、先月分を作り直す。",
            "作り直しには二時間かかり、その間は画面に古い値が出る。",
            "佐藤さんに連絡済み。",
            "再発を防ぐため、集計の前に重複を消す処理を足し、同じ会員が二度数えられたら警告を出すようにした。",
        ]
        found = rules("".join(sentences) + "\n")
        self.assertNotIn("uniform_sentence_length", found)
        self.assertNotIn("no_long_sentence", found)

    def test_few_sentences_are_not_measured(self):
        found = rules("直した。確認した。出した。\n")
        self.assertNotIn("uniform_sentence_length", found)
        self.assertNotIn("no_long_sentence", found)


if __name__ == "__main__":
    unittest.main()
