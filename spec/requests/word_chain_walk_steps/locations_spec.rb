require 'rails_helper'

RSpec.describe 'WordChainWalks::Locations', type: :request do
  let(:user) { FactoryBot.create(:user) }
  let(:other_user) { FactoryBot.create(:user) }
  let(:word_chain_walk) do
    FactoryBot.create(:word_chain_walk, user: user, start_char: 'り')
  end
  let(:other_word_chain_walk) do
    FactoryBot.create(:word_chain_walk, user: other_user, start_char: 'り')
  end

  describe 'DELETE /word_chain_walks/:word_chain_walk_id/word_chain_walk_steps/:word_chain_walk_step_id/location' do
    context '自分の散歩の場合' do
      it '記録の位置情報だけを削除できること' do
        word_chain_walk_step = FactoryBot.create(
                                :word_chain_walk_step,
                                :with_image,
                                word_chain_walk: word_chain_walk,
                                word: 'りんご',
                                memo: '赤いりんご',
                                latitude: 35.681236,
                                longitude: 139.767125
                              )

        log_in(user)

        delete word_chain_walk_word_chain_walk_step_location_path(word_chain_walk, word_chain_walk_step)

        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(word_chain_walk_word_chain_walk_step_path(word_chain_walk, word_chain_walk_step))
        expect(word_chain_walk_step.reload).to have_attributes(
          latitude: nil,
          longitude: nil,
          word: 'りんご',
          memo: '赤いりんご'
        )
      end
    end

    context '他人の散歩の場合' do
      it '記録の位置情報を削除できないこと' do
        other_word_chain_walk_step = FactoryBot.create(
                                      :word_chain_walk_step,
                                      :with_image,
                                      word_chain_walk: other_word_chain_walk,
                                      word: 'りんご',
                                      memo: '赤いりんご',
                                      latitude: 35.681236,
                                      longitude: 139.767125
                                    )

        log_in(user)

        expect do
          delete word_chain_walk_word_chain_walk_step_location_path(other_word_chain_walk, other_word_chain_walk_step)
        end.not_to change { other_word_chain_walk_step.reload.attributes.slice('latitude', 'longitude') }

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
