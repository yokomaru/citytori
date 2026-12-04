require 'rails_helper'

RSpec.describe 'WordChainWalkSteps', type: :system do
  before do
    driven_by(:selenium_chrome_headless)
  end

  let(:user) { FactoryBot.create(:user) }

  let(:word_chain_walk) do
    FactoryBot.create(:word_chain_walk, user: user, start_char: 'り')
  end

  let(:word_chain_walk_step) do
    FactoryBot.create(
      :word_chain_walk_step,
      :with_image,
      word_chain_walk: word_chain_walk,
      word: 'りんご',
      memo: '赤いりんご'
    )
  end

  scenario 'ステップ詳細画面からメモが編集できること' do
    log_in(user)

    visit word_chain_walk_word_chain_walk_step_path(word_chain_walk, word_chain_walk_step)
    click_link 'メモを編集', exact: true
    fill_in 'メモ', with: 'メモを更新した'

    click_button 'メモを更新する'

    expect(page).to have_content('メモを更新した')
    expect(page).to have_css('#flash_messages .notice-toast', text: 'メモを更新しました')
    expect(page).to have_current_path word_chain_walk_word_chain_walk_step_path(word_chain_walk, word_chain_walk_step)
  end

  scenario 'キャンセルを押したらステップ詳細画面からメモが編集されないこと' do
    log_in(user)

    visit word_chain_walk_word_chain_walk_step_path(word_chain_walk, word_chain_walk_step)
    click_link 'メモを編集', exact: true
    fill_in 'メモ', with: 'メモを更新した'

    click_link 'キャンセル'

    expect(page).to have_content('赤いりんご')
    expect(page).to have_current_path word_chain_walk_word_chain_walk_step_path(word_chain_walk, word_chain_walk_step)
  end

  scenario '位置情報を削除すると見つけた場所がセクションごと表示されなくなること' do
    log_in(user)

    word_chain_walk_step.update!(latitude: 35.681236, longitude: 139.767125)

    visit word_chain_walk_word_chain_walk_step_path(word_chain_walk, word_chain_walk_step)

    accept_confirm('位置情報を削除するため地図が表示されなくなります。よろしいですか？') do
      click_button '位置情報を削除'
    end

    expect(page).to have_content('位置情報を削除しました。')
    expect(page).to have_no_content('見つけた場所')
  end

  scenario '位置情報を削除をキャンセルすると見つけた場所はそのまま表示されること' do
    log_in(user)

    word_chain_walk_step.update!(latitude: 35.681236, longitude: 139.767125)

    visit word_chain_walk_word_chain_walk_step_path(word_chain_walk, word_chain_walk_step)

    dismiss_confirm('位置情報を削除するため地図が表示されなくなります。よろしいですか？') do
      click_button '位置情報を削除'
    end

    expect(page).to have_no_content('位置情報を削除しました。')
    expect(page).to have_content('見つけた場所')
  end
end
