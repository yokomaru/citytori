class WordChainWalkStep < ApplicationRecord
  NORMALIZED_HIRAGANA_CHARS = {
    "が" => "か", "ぎ" => "き", "ぐ" => "く", "げ" => "け", "ご" => "こ",
    "ざ" => "さ", "じ" => "し", "ず" => "す", "ぜ" => "せ", "ぞ" => "そ",
    "だ" => "た", "ぢ" => "ち", "づ" => "つ", "で" => "て", "ど" => "と",
    "ば" => "は", "び" => "ひ", "ぶ" => "ふ", "べ" => "へ", "ぼ" => "ほ",
    "ゔ" => "う",
    "ぱ" => "は", "ぴ" => "ひ", "ぷ" => "ふ", "ぺ" => "へ", "ぽ" => "ほ",
    "ぁ" => "あ", "ぃ" => "い", "ぅ" => "う", "ぇ" => "え", "ぉ" => "お",
    "ゃ" => "や", "ゅ" => "ゆ", "ょ" => "よ", "っ" => "つ", "ゎ" => "わ",
    "ゕ" => "か", "ゖ" => "け"
  }.freeze

  belongs_to :word_chain_walk

  has_one_attached :image do |attachable|
    attachable.variant :thumbnail, resize_to_fill: [ 112, 112 ], saver: { keep: "icc" }
    attachable.variant :card, resize_to_fill: [ 240, 180 ], saver: { keep: "icc" }
    attachable.variant :detail, resize_to_limit: [ 800, 800 ], saver: { keep: "icc" }
    attachable.variant :summary, resize_to_limit: [ 600, 600 ], saver: { keep: "icc" }
  end

  validates :word, presence: true
  validates :word, length: { maximum: 100 }
  validates :word, format: { with: /\A[ぁ-ん][ぁ-んー]*\z/, message: "はひらがなとのばし棒(ー)で入力してください" }
  validates :latitude, numericality: { greater_than_or_equal_to: -90, less_than_or_equal_to: 90, allow_nil: true }
  validates :longitude, numericality: { greater_than_or_equal_to: -180, less_than_or_equal_to: 180, allow_nil: true }

  validate :image_attached
  validate :image_size
  validate :image_content_type
  validate :must_connect_previous_char, on: :create
  validate :word_chain_walk_must_not_be_finished, on: :create
  validate :latitude_and_longitude_must_be_both_present_or_blank

  def normalize_first_char
    normalize_char(word[0])
  end

  def normalize_last_char
    removal_dash_word = word.sub(/ー+\z/, "")
    normalize_char(removal_dash_word[-1])
  end

  def save_with_image(image)
    return false unless valid?

    begin
      processed_image = ImageMetadataRemover.new(image, content_type: self.image.blob.content_type).call
      processed_file = processed_image[:io]
      self.image = processed_image
      save_with_completion
    rescue Vips::Error
      errors.add(:image, "画像を処理できませんでした")
      false
    ensure
      processed_file&.close!
    end
  end

  private

  def normalize_char(char)
    NORMALIZED_HIRAGANA_CHARS.fetch(char, char)
  end

  def image_attached
    errors.add(:image, "を添付してください") unless image.attached?
  end

  def image_size
    return unless image.attached?
    errors.add(:image, "は10MB以下にしてください") if image.blob.byte_size > 10.megabytes
  end

  def image_content_type
    return unless image.attached?

    allowed_types = [ "image/png", "image/jpeg" ]

    unless allowed_types.include?(image.blob.content_type)
      errors.add(:image, "はPNGまたはJPEG形式の画像にしてください")
    end
  end

  def must_connect_previous_char
    return if word.blank?
    return if word_chain_walk.blank?

    return if word_chain_walk.target_char == normalize_first_char

    errors.add(:word, "と前の文字が繋がっていません")
  end

  def word_chain_walk_must_not_be_finished
    return if word_chain_walk.blank?
    return unless word_chain_walk.finished?

    errors.add(:base, "終了済みの散歩にはステップを追加できません")
  end

  def latitude_and_longitude_must_be_both_present_or_blank
    return if latitude.blank? && longitude.blank?
    return if latitude.present? && longitude.present?

    errors.add(:base, "緯度と経度は両方入力してください")
  end

  def save_with_completion
    transaction do
      save!
      word_chain_walk.finish! if normalize_last_char == "ん"
      true
    end
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotSaved
    word_chain_walk.reload
    errors.add(:base, "ことばを保存できませんでした") if errors.empty?
    false
  end
end
