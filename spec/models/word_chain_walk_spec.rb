require 'rails_helper'

RSpec.describe WordChainWalk, type: :model do
  it 'has a valid factory' do
    expect(FactoryBot.build(:word_chain_walk)).to be_valid
  end

  it 'userがない場合は無効であること' do
    word_chain_walk = FactoryBot.build(:word_chain_walk, user: nil)

    expect(word_chain_walk).to be_invalid
  end

  it 'userを削除した場合、紐づくWordChainWalkも削除されること' do
    user = FactoryBot.create(:user)
    FactoryBot.create(:word_chain_walk, user: user)

    expect { user.destroy }.to change(described_class, :count).by(-1)
  end

  it 'start_charが空の時は無効であること' do
    word_chain_walk = FactoryBot.build(:word_chain_walk, start_char: nil)
    expect(word_chain_walk).to be_invalid
  end

  it 'start_charがひらがなで1文字場合は有効であること' do
    word_chain_walk = FactoryBot.build(:word_chain_walk, start_char: 'り')
    expect(word_chain_walk).to be_valid
  end

  it 'start_charがひらがなで1文字だが小文字の場合は無効であること' do
    word_chain_walk = FactoryBot.build(:word_chain_walk, start_char: 'ぁ')
    expect(word_chain_walk).to be_invalid
  end

  it 'start_charがひらがなで2文字の場合は無効であること' do
    word_chain_walk = FactoryBot.build(:word_chain_walk, start_char: 'あり')
    expect(word_chain_walk).to be_invalid
  end

  it 'start_charがひらがな以外で2文字以上場合は無効であること' do
    word_chain_walk = FactoryBot.build(:word_chain_walk, start_char: 'ABC')
    expect(word_chain_walk).to be_invalid
  end

  it 'started_atが空の時無効であること' do
    word_chain_walk = FactoryBot.build(:word_chain_walk, started_at: nil)
    expect(word_chain_walk).to be_invalid
  end

  it 'finished_atが空の場合は有効であること' do
    word_chain_walk = FactoryBot.build(:word_chain_walk, finished_at: nil)
    expect(word_chain_walk).to be_valid
  end

  it 'finished_atがstarted_atより前の時は無効であること' do
    word_chain_walk = FactoryBot.build(:word_chain_walk, started_at: Time.zone.local(2026, 6, 2, 10, 0, 0),
                                                         finished_at: Time.zone.local(2026, 6, 1, 10, 0, 0))
    expect(word_chain_walk).to be_invalid
  end

  it 'ランダムなひらがな1文字が返ってくること' do
    word_chain_walk = described_class.new(started_at: Time.zone.local(2026, 6, 2, 10, 0, 0))

    expect(word_chain_walk.start_char).to match(/\A[あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわを]\z/)
  end

  describe "#finished?" do
    context "終了日がある場合" do
      it '終了済みだと判定されること' do
        word_chain_walk = FactoryBot.build(:word_chain_walk, started_at: Time.zone.local(2026, 6, 2, 10, 0, 0),
                                                            finished_at: Time.zone.local(2026, 6, 3, 10, 0, 0))
        expect(word_chain_walk.finished?).to be true
      end
    end

    context "終了日がない場合" do
      it '終了済みではないと判定されること' do
        word_chain_walk = FactoryBot.build(:word_chain_walk, finished_at: nil)

        expect(word_chain_walk.finished?).to be false
      end
    end
  end

  describe "#latest_step" do
    context "記録がある場合" do
      it '最新の記録が取得できること' do
        word_chain_walk = FactoryBot.create(:word_chain_walk, start_char: 'り')
        FactoryBot.create(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'りんご')
        new_step = FactoryBot.create(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'ごりら')

        expect(word_chain_walk.latest_step).to eq(new_step)
      end
    end

    context "記録がない場合" do
      it 'nilが帰ってくること' do
        word_chain_walk = FactoryBot.build(:word_chain_walk, start_char: 'り')

        expect(word_chain_walk.latest_step).to be_nil
      end
    end
  end

  describe "#target_char" do
    context "記録がある場合" do
      it '登録済みの最新ステップのwordの最後の1文字現在探している文字を取得できること' do
        word_chain_walk = FactoryBot.create(:word_chain_walk, start_char: 'り')
        FactoryBot.create(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'りんご')

        expect(word_chain_walk.target_char).to eq('こ')
      end
    end

    context "記録がない場合" do
      it 'start_charが現在探している文字として表示できること' do
        word_chain_walk = FactoryBot.build(:word_chain_walk, start_char: 'り')

        expect(word_chain_walk.target_char).to eq('り')
      end
    end
  end

  describe "#elapsed_seconds" do
    context "進行中の場合" do
      it 'まだ終了していない場合は現在時間から開始時間を引いた時間が帰ってくること' do
        word_chain_walk = FactoryBot.build(:word_chain_walk, started_at: Time.zone.local(2026, 6, 2, 10, 0, 0))
        travel_to Time.zone.local(2026, 6, 2, 11, 30, 0) do
          expect(word_chain_walk.elapsed_seconds).to eq 5400
        end
      end
    end

    context "完了済みの場合" do
      it '終了済み場合は終了時間から開始時間を引いた時間が帰ってくること' do
        word_chain_walk = FactoryBot.build(:word_chain_walk, started_at: Time.zone.local(2026, 6, 2, 10, 0, 0),
                                                            finished_at: Time.zone.local(2026, 6, 2, 11, 20, 21))
        expect(word_chain_walk.elapsed_seconds).to eq 4821
      end
    end
  end

  it 'activeはfinished_atがnilの散歩を返すこと' do
    active_walk = FactoryBot.create(:word_chain_walk, finished_at: nil)
    FactoryBot.create(
      :word_chain_walk,
      finished_at: Time.zone.local(2026, 6, 1, 11, 0, 0)
    )

    expect(described_class.active).to contain_exactly(active_walk)
  end

  it 'finishedはfinished_atがある散歩を返すこと' do
    FactoryBot.create(:word_chain_walk, finished_at: nil)
    finished_walk =
      FactoryBot.create(
        :word_chain_walk,
        finished_at: Time.zone.local(2026, 6, 1, 11, 0, 0)
      )

    expect(described_class.finished).to contain_exactly(finished_walk)
  end

  describe "#finish" do
    context "進行中の場合" do
      it 'finishを実行すると終了状態になること' do
        word_chain_walk = FactoryBot.create(:word_chain_walk, finished_at: nil)
        word_chain_walk.finish
        expect(word_chain_walk).to be_finished
      end
    end

    context "完了済みの場合" do
      it '完了済みの場合はfinished_atを上書きしないこと' do
        word_chain_walk = FactoryBot.create(:word_chain_walk, finished_at: 1.day.ago)

        expect do
          word_chain_walk.finish
        end.not_to change { word_chain_walk.reload.finished_at }
      end
    end
  end

  describe "#finish!" do
    context "進行中の場合" do
      it 'finish!を実行すると終了状態になること' do
        word_chain_walk = FactoryBot.create(:word_chain_walk, finished_at: nil)

        expect(word_chain_walk.finish!).to be true
        expect(word_chain_walk.reload).to be_finished
      end
    end

    context "完了済みの場合" do
      it '例外が発生し、finished_atを上書きしないこと' do
        word_chain_walk = FactoryBot.create(:word_chain_walk, finished_at: 1.day.ago)
        finished_at = word_chain_walk.finished_at

        expect do
          word_chain_walk.finish!
        end.to raise_error(ActiveRecord::RecordInvalid)

        expect(word_chain_walk.reload.finished_at).to eq(finished_at)
      end
    end

    context "完了日時が開始日時より前になる場合" do
      it '例外が発生し、終了状態にならないこと' do
        word_chain_walk = FactoryBot.create(:word_chain_walk, started_at: 1.day.from_now)

        expect do
          word_chain_walk.finish!
        end.to raise_error(ActiveRecord::RecordInvalid)

        expect(word_chain_walk.reload).not_to be_finished
      end
    end
  end

  describe "進行中の散歩は1つのみ作成可能" do
    context "既存の進行中の散歩がない場合" do
      it '進行中の散歩を作成できる' do
        user = FactoryBot.create(:user)
        FactoryBot.create(:word_chain_walk, user: user, finished_at: 1.day.ago)
        word_chain_walk = FactoryBot.build(:word_chain_walk, user: user)

        expect(word_chain_walk).to be_valid
      end
    end

    context "既存の進行中の散歩がある場合" do
      it '進行中の散歩を作成できない' do
        user = FactoryBot.create(:user)
        FactoryBot.create(:word_chain_walk, user: user)
        word_chain_walk = FactoryBot.build(:word_chain_walk, user: user)

        expect(word_chain_walk).to be_invalid
        expect(word_chain_walk.errors[:base]).to include('進行中の散歩があるため新しい散歩を作成できません')
      end
    end
  end

  describe "#allowed_start_chars" do
    context "ひらがな1文字のみに紐づく場合" do
      it '空の配列が返ってくること' do
        user = FactoryBot.create(:user)
        word_chain_walk = FactoryBot.create(:word_chain_walk, user: user, start_char: "ま")

        expect(word_chain_walk.allowed_start_chars).to eq []
      end
    end

    context "複数の文字に紐づく文字の場合は" do
      it '複数の要素の配列が返ってくること' do
        user = FactoryBot.create(:user)
        word_chain_walk = FactoryBot.create(:word_chain_walk, user: user, start_char: "は")

        expect(word_chain_walk.allowed_start_chars).to eq [ "ば", "ぱ" ]
      end
    end
  end
end
