class User < ApplicationRecord
  has_many :word_chain_walks, dependent: :destroy
  has_one :active_word_chain_walk, -> { active }, class_name: "WordChainWalk"

  validates :provider, presence: true, uniqueness: { scope: :uid }
  validates :uid, presence: true
  validates :email, presence: true
  validates :name, presence: true

  def self.find_or_create_from_omniauth(auth)
    find_or_create_by!(
      provider: auth.provider,
      uid: auth.uid
    ) do |user|
      user.email = auth.info.email
      user.name = auth.info.name
    end
  end
end
