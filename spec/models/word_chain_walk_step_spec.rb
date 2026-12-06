require 'rails_helper'

RSpec.describe WordChainWalkStep, type: :model do
  let(:word_chain_walk) { FactoryBot.create(:word_chain_walk, start_char: 'り') }
  let(:finished_word_chain_walk) do
    FactoryBot.create(
      :word_chain_walk,
      start_char: 'り',
      finished_at: Time.current
    )
  end

  it 'has a valid factory' do
    word_chain_walk_step =
      FactoryBot.build(
        :word_chain_walk_step,
        :with_image,
        word_chain_walk: word_chain_walk,
        word: 'りんご'
      )

    expect(word_chain_walk_step).to be_valid
  end

  it 'word_chain_walkがない場合は無効であること' do
    word_chain_walk_step =
      FactoryBot.build(:word_chain_walk_step, :with_image, word_chain_walk: nil)

    expect(word_chain_walk_step).to be_invalid
  end

  it 'WordChainWalkを削除した場合、紐づくStepも削除されること' do
    FactoryBot.create(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'りんご')
    expect { word_chain_walk.destroy }.to change(described_class, :count).by(-1)
  end

  it 'wordがなければ無効であること' do
    word_chain_walk_step = FactoryBot.build(:word_chain_walk_step, :with_image, word: nil)
    expect(word_chain_walk_step).to be_invalid
  end

  it 'wordが101文字以上の場合は無効であること' do
    word_chain_walk_step = FactoryBot.build(:word_chain_walk_step, :with_image, word: 'あ' * 101)
    expect(word_chain_walk_step).to be_invalid
  end

  it 'wordがひらがなと伸ばし棒のみの場合は有効であること' do
    word_chain_walk_step = FactoryBot.build(:word_chain_walk_step, :with_image, word: 'あいうえおー')
    expect(word_chain_walk_step).to be_valid
  end

  it 'wordの先頭が伸ばし棒の場合は無効であること' do
    word_chain_walk_step = FactoryBot.build(:word_chain_walk_step, :with_image, word: 'ーあいうえお')
    expect(word_chain_walk_step).to be_invalid
  end

  it 'wordにカタカナが含まれる場合は無効であること' do
    word_chain_walk_step = FactoryBot.build(:word_chain_walk_step, :with_image, word: 'アイウエオ')
    expect(word_chain_walk_step).to be_invalid
    expect(word_chain_walk_step.errors[:word]).to include('はひらがなとのばし棒(ー)で入力してください')
  end

  describe "しりとりがつながるかどうか" do
    context "1つ目の見つけたことば" do
      it '散歩の開始文字から始まる場合は有効であること' do
        next_step = FactoryBot.build(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'りんご')
        expect(next_step).to be_valid
      end

      it '散歩の開始文字から始まらない場合は無効であること' do
        next_step = FactoryBot.build(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'ごりら')
        expect(next_step).to be_invalid
      end
    end

    context "2つ目以降の見つけたことば" do
      it '直前の見つけた言葉の最後の文字から始まる場合は有効であること' do
        FactoryBot.create(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'りんご')
        second_step = FactoryBot.build(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'ごりら')
        expect(second_step).to be_valid
      end

      it '直前の見つけた言葉の最後の文字から始まらない場合は無効であること' do
        FactoryBot.create(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'りんご')
        second_step = FactoryBot.build(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'らっぱ')
        expect(second_step).to be_invalid
      end
    end
  end

  it 'しりとり散歩が終了済みなら新規ステップの追加はできない' do
    FactoryBot.create(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'りんご')
    word_chain_walk.update(finished_at: Time.zone.local(2026, 6, 6, 10, 0, 0))
    next_step =
      FactoryBot.build(
        :word_chain_walk_step,
        :with_image,
        word_chain_walk: word_chain_walk,
        word: 'ごりら'
      )

    expect(next_step).to be_invalid
  end

  it '画像がない場合は無効であること' do
    word_chain_walk_step = FactoryBot.build(:word_chain_walk_step)

    expect(word_chain_walk_step).to be_invalid
  end

  it '紐づく散歩が完了済みの場合はStepを追加できないこと' do
    word_chain_walk_step =
      FactoryBot.build(
        :word_chain_walk_step,
        :with_image,
        word_chain_walk: finished_word_chain_walk,
        word: 'りんご'
      )

    expect(word_chain_walk_step).to be_invalid
    expect(word_chain_walk_step.errors[:base]).to include(
      '終了済みの散歩にはステップを追加できません'
    )
  end

  describe "座標(緯度と経度)" do
    context "両方ある場合" do
      it "正常な緯度と経度の場合は有効であること" do
          word_chain_walk_step =
            FactoryBot.build(
              :word_chain_walk_step,
              :with_image,
              word_chain_walk: word_chain_walk,
              word: "りんご",
              latitude: 35.681236,
              longitude: 139.767125
            )

          expect(word_chain_walk_step).to be_valid
      end

        it "緯度が範囲外の場合は無効であること" do
          word_chain_walk_step =
            FactoryBot.build(
              :word_chain_walk_step,
              :with_image,
              word_chain_walk: word_chain_walk,
              word: "りんご",
              latitude: 91,
              longitude: 139.767125
            )

          expect(word_chain_walk_step).to be_invalid
        end

        it "経度が範囲外の場合は無効であること" do
          word_chain_walk_step =
            FactoryBot.build(
              :word_chain_walk_step,
              :with_image,
              word_chain_walk: word_chain_walk,
              word: "りんご",
              latitude: 35.681236,
              longitude: 181
            )

          expect(word_chain_walk_step).to be_invalid
        end
    end

    context "両方ない場合" do
      it "有効であること" do
        word_chain_walk_step =
          FactoryBot.build(
            :word_chain_walk_step,
            :with_image,
            word_chain_walk: word_chain_walk,
            word: "りんご",
            latitude: nil,
            longitude: nil
          )

        expect(word_chain_walk_step).to be_valid
      end
    end

    context "片方だけの場合" do
      it "緯度だけある場合は無効であること" do
        word_chain_walk_step =
          FactoryBot.build(
            :word_chain_walk_step,
            :with_image,
            word_chain_walk: word_chain_walk,
            word: "りんご",
            latitude: 35.681236,
            longitude: nil
          )

        expect(word_chain_walk_step).to be_invalid
      end

      it "経度だけある場合は無効であること" do
        word_chain_walk_step =
          FactoryBot.build(
            :word_chain_walk_step,
            :with_image,
            word_chain_walk: word_chain_walk,
            word: "りんご",
            latitude: nil,
            longitude: 139.767125
          )

        expect(word_chain_walk_step).to be_invalid
      end
    end
  end

  it '10MBの画像は有効である' do
    step = FactoryBot.build(:word_chain_walk_step, word_chain_walk: word_chain_walk, word: 'りんご')

    step.image = fixture_file_upload("spec/fixtures/files/10MB.png")

    expect(step).to be_valid
  end

  it '10MB以上のサイズの画像は無効である' do
    step = FactoryBot.build(:word_chain_walk_step, word_chain_walk: word_chain_walk, word: 'りんご')

    step.image = fixture_file_upload("spec/fixtures/files/11MB.png")

    expect(step).to be_invalid
    expect(step.errors[:image]).to include("は10MB以下にしてください")
  end

  it "PNGファイルは有効であること" do
    step = FactoryBot.build(
        :word_chain_walk_step,
        word_chain_walk: word_chain_walk,
        word: "りんご"
      )

    step.image = fixture_file_upload("spec/fixtures/files/480x320.png")

    expect(step).to be_valid
  end

  it "JPEGファイルは有効であること" do
    step = FactoryBot.build(:word_chain_walk_step)

    step.image = fixture_file_upload("spec/fixtures/files/test_jpeg.jpeg")

    expect(step).to be_valid
  end

  it "PNG、JPEG以外のファイルは無効であること" do
    step = FactoryBot.build(:word_chain_walk_step)

    step.image = fixture_file_upload("spec/fixtures/files/test_pdf.pdf")

    expect(step).to be_invalid
    expect(step.errors[:image]).to include("はPNGまたはJPEG形式の画像にしてください")
  end

  it 'WebPをJPEGとして渡しても無効であること' do
    uploaded_image = Rack::Test::UploadedFile.new(
      Rails.root.join('app/assets/images/walk-example.webp'),
      'image/jpeg',
      original_filename: 'webp.jpg'
    )
    step = word_chain_walk.word_chain_walk_steps.build(
      word: 'りんご',
      image: uploaded_image
    )

    expect(step).to be_invalid
    expect(step.errors[:image]).to include('はPNGまたはJPEG形式の画像にしてください')
  end

  it "完了していない散歩のメモを更新できること" do
    word_chain_walk_step = FactoryBot.create(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'りんご', memo: 'メモ更新前')

    expect(
      word_chain_walk_step.update(memo: "メモを更新した")
    ).to be(true)

    expect(word_chain_walk_step.memo).to eq("メモを更新した")
  end

  it "完了済みの散歩のメモを更新できること" do
    word_chain_walk_step = FactoryBot.create(:word_chain_walk_step, :with_image, word_chain_walk: word_chain_walk, word: 'りんご', memo: 'メモ更新前')
    word_chain_walk.update!(finished_at: Time.current)

    expect(
      word_chain_walk_step.update(memo: "メモを更新した")
    ).to be(true)

    expect(word_chain_walk_step.memo).to eq("メモを更新した")
  end

  describe "#normalize_first_char" do
    it "通常のひらがなはそのまま先頭の文字を返すこと" do
      step = FactoryBot.build(:word_chain_walk_step)

      step.word = "いるか"
      expect(step.normalize_first_char).to eq("い")
    end

    it "濁音は静音に変換してから先頭の文字を返すこと" do
      step = FactoryBot.build(:word_chain_walk_step)

      step.word = "がくせい"

      expect(step.normalize_first_char).to eq("か")
    end

    it "半濁音は清音に変換から先頭の文字を返すこと" do
      step = FactoryBot.build(:word_chain_walk_step)

      step.word = "ぱん"

      expect(step.normalize_first_char).to eq("は")
    end

    it "小文字は通常文字に変換から先頭の文字を返すこと" do
      step = FactoryBot.build(:word_chain_walk_step)

      step.word = "ゃさい"

      expect(step.normalize_first_char).to eq("や")
    end
  end

  describe "#normalize_last_char" do
    it "通常のひらがなはそのまま末尾の文字を返すこと" do
      step = FactoryBot.build(:word_chain_walk_step)

      step.word = "いるか"

      expect(step.normalize_last_char).to eq("か")
    end

    it "濁音は静音に変換してから末尾の文字を返すこと" do
      step = FactoryBot.build(:word_chain_walk_step)

      step.word = "りんご"

      expect(step.normalize_last_char).to eq("こ")
    end

    it "小文字は通常文字に変換から末尾の文字を返すこと" do
      step = FactoryBot.build(:word_chain_walk_step)

      step.word = "きゃ"

      expect(step.normalize_last_char).to eq("や")
    end

    it "末尾の伸ばし棒がある場合は伸ばし棒を除去した末尾の文字を返すこと" do
      step = FactoryBot.build(:word_chain_walk_step)

      step.word = "こーひー"

      expect(step.normalize_last_char).to eq("ひ")
    end

    it "末尾の伸ばし棒が複数ある場合も伸ばし棒を除去した末尾の文字を返すこと" do
      step = FactoryBot.build(:word_chain_walk_step)

      step.word = "こーひーー"

      expect(step.normalize_last_char).to eq("ひ")
    end
  end

  describe 'variant定義のExif情報削除オプション(saver: { keep: "icc" })' do
    let(:word_chain_walk_step) do
      FactoryBot.create(
          :word_chain_walk_step,
          word_chain_walk: word_chain_walk,
          word: 'りんご',
          image: fixture_file_upload(
            Rails.root.join("spec/fixtures/files/test_metadata.jpg"),
            "image/jpeg"
          )
        )
    end

    context "variantを使用しない" do
      it "Exif・GPS情報とICCプロファイルが含まれていること" do
        image = Vips::Image.new_from_buffer(word_chain_walk_step.image.download, "")

        expect(image.get_fields.grep(/gps/i)).not_to be_empty
        expect(image.get_fields.grep(/exif/i)).not_to be_empty
        expect(image.get_fields).to include("icc-profile-data")
      end
    end

    context "thumbnail" do
      it "Exif・GPS情報が削除され、ICCプロファイルが保持されていること" do
        variant = word_chain_walk_step.image.variant(:thumbnail).processed
        image = Vips::Image.new_from_buffer(variant.download, "")

        expect(image.get_fields.grep(/gps/i)).to be_empty
        expect(image.get_fields.grep(/exif/i)).to be_empty
        expect(image.get_fields).to include("icc-profile-data")
      end
    end

    context "card" do
      it "Exif・GPS情報が削除され、ICCプロファイルが保持されていること" do
        variant = word_chain_walk_step.image.variant(:card).processed
        image = Vips::Image.new_from_buffer(variant.download, "")

        expect(image.get_fields.grep(/gps/i)).to be_empty
        expect(image.get_fields.grep(/exif/i)).to be_empty
        expect(image.get_fields).to include("icc-profile-data")
      end
    end

    context "detail" do
      it "Exif・GPS情報が削除され、ICCプロファイルが保持されていること" do
        variant = word_chain_walk_step.image.variant(:detail).processed
        image = Vips::Image.new_from_buffer(variant.download, "")

        expect(image.get_fields.grep(/gps/i)).to be_empty
        expect(image.get_fields.grep(/exif/i)).to be_empty
        expect(image.get_fields).to include("icc-profile-data")
      end
    end

    context "summary" do
      it "Exif・GPS情報が削除され、ICCプロファイルが保持されていること" do
        variant = word_chain_walk_step.image.variant(:summary).processed
        image = Vips::Image.new_from_buffer(variant.download, "")

        expect(image.get_fields.grep(/gps/i)).to be_empty
        expect(image.get_fields.grep(/exif/i)).to be_empty
        expect(image.get_fields).to include("icc-profile-data")
      end
    end
  end

  describe '#save_with_image' do
    context '保存できる場合' do
      it '有効な記録を画像付きで保存するとtrueを返すこと' do
        uploaded_image = fixture_file_upload(
          'spec/fixtures/files/test_metadata.jpg',
          'image/jpeg'
        )
        step = word_chain_walk.word_chain_walk_steps.build(
          word: 'りんご',
          image: uploaded_image
        )

        expect(step.save_with_image(uploaded_image)).to be(true)
        expect(step.reload.image).to be_attached
      end

      it 'JPEGとして渡されたPNGをPNGとして保存すること' do
        uploaded_image = Rack::Test::UploadedFile.new(
          Rails.root.join('spec/fixtures/files/transparent.png'),
          'image/jpeg',
          original_filename: 'transparent.jpg'
        )
        step = word_chain_walk.word_chain_walk_steps.build(
          word: 'りんご',
          image: uploaded_image
        )

        step.save_with_image(uploaded_image)

        saved_image = step.reload.image
        expect(saved_image.filename.to_s).to eq('transparent.png')
        expect(saved_image.blob.content_type).to eq('image/png')
      end

      it '「ん」で終わることばを保存すると散歩が完了すること' do
        uploaded_image = fixture_file_upload(
          'spec/fixtures/files/test_metadata.jpg',
          'image/jpeg'
        )
        step = word_chain_walk.word_chain_walk_steps.build(
          word: 'りぼん',
          image: uploaded_image
        )

        expect(step.save_with_image(uploaded_image)).to be(true)
        expect(step.reload.image.download).not_to be_empty
        expect(word_chain_walk.reload).to be_finished
      end

      it '末尾の伸ばし棒を除くと「ん」で終わることばを保存すると散歩が完了すること' do
        uploaded_image = fixture_file_upload(
          'spec/fixtures/files/test_metadata.jpg',
          'image/jpeg'
        )
        step = word_chain_walk.word_chain_walk_steps.build(
          word: 'りぼんー',
          image: uploaded_image
        )

        expect(step.save_with_image(uploaded_image)).to be(true)
        expect(step.reload.image.download).not_to be_empty
        expect(word_chain_walk.reload).to be_finished
      end
    end

    context '保存できない場合' do
      it 'バリデーションエラーがある場合はfalseを返すこと' do
        step = word_chain_walk.word_chain_walk_steps.build(word: 'りんご')

        expect(step.save_with_image(nil)).to be(false)
      end

      it 'ImageMetadataRemoverでVips::Errorが発生した場合はfalseを返すこと' do
        uploaded_image = fixture_file_upload('spec/fixtures/files/test_metadata.jpg', 'image/jpeg')
        step = word_chain_walk.word_chain_walk_steps.build(word: 'りんご', image: uploaded_image)

        remover = instance_double(ImageMetadataRemover)
        allow(ImageMetadataRemover).to receive(:new).and_return(remover)
        allow(remover).to receive(:call).and_raise(Vips::Error)

        expect(step.save_with_image(uploaded_image)).to be(false)
      end

      it '散歩の完了に失敗した場合は記録も保存されないこと' do
        word_chain_walk.update!(started_at: 1.day.from_now)

        uploaded_image = fixture_file_upload(
          'spec/fixtures/files/test_metadata.jpg',
          'image/jpeg'
        )
        step = word_chain_walk.word_chain_walk_steps.build(
          word: 'りぼん',
          image: uploaded_image
        )

        expect do
          expect(step.save_with_image(uploaded_image)).to be(false)
        end.not_to change(described_class, :count)

        expect(word_chain_walk).not_to be_finished
        expect(word_chain_walk.reload).not_to be_finished
        expect(step.errors[:base]).to include('ことばを保存できませんでした')
      end
    end
  end
end
