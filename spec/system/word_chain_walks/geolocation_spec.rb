require 'rails_helper'

RSpec.describe 'Geolocation', type: :system do
  before { driven_by(:selenium_chrome_headless) }

  let(:user) { FactoryBot.create(:user) }
  let(:word_chain_walk) { FactoryBot.create(:word_chain_walk, user: user, start_char: 'り') }

  scenario '待機期限後は登録ボタンが有効になり、遅れて取得に成功しても座標や失敗表示が変わらないこと' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    page.execute_script <<~JS
      navigator.geolocation.getCurrentPosition = (success) => {
        window.finishGeolocation = success;
      };
    JS

    attach_file('word_chain_walk_step_image', Rails.root.join('spec/fixtures/files/480x320.png'), make_visible: true)

    within 'dialog[open]' do
      expect(page).to have_button('写真とことばを記録する', disabled: true)
      expect(page).to have_content('位置情報なしで記録します。', wait: 15)
      expect(page).to have_button('写真とことばを記録する', disabled: false)

      page.execute_script <<~JS
        window.finishGeolocation({ coords: { latitude: 35.6586, longitude: 139.7454 } });
      JS

      expect(page).to have_field('word_chain_walk_step_latitude', with: '', type: 'hidden', visible: :all)
      expect(page).to have_field('word_chain_walk_step_longitude', with: '', type: 'hidden', visible: :all)
      expect(page).to have_content('位置情報なしで記録します。')
      expect(page).to have_button('写真とことばを記録する', disabled: false)
    end
  end

  scenario 'キャンセル後に届いた位置情報は反映されない' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    page.execute_script <<~JS
      navigator.geolocation.getCurrentPosition = (success) => {
        window.finishGeolocation = success;
      };
    JS

    attach_file('word_chain_walk_step_image', Rails.root.join('spec/fixtures/files/480x320.png'), make_visible: true)

    within 'dialog[open]' do
      expect(page).to have_content('位置情報を確認しています')
      click_button 'キャンセル'
    end
    expect(page).to have_no_css('dialog[open]')

    page.execute_script <<~JS
      window.finishGeolocation({ coords: { latitude: 35.6586, longitude: 139.7454 } });
    JS

    expect(page).to have_field('word_chain_walk_step_latitude', with: '', type: 'hidden', visible: :all)
    expect(page).to have_field('word_chain_walk_step_longitude', with: '', type: 'hidden', visible: :all)
    expect(page).to have_button('写真とことばを記録する', disabled: true, visible: :all)
  end

  scenario '位置情報の保存設定を切り替えても取得済みの座標が変わらない' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      within 'dialog[open]' do
        expect(page).to have_content('位置情報を取得できました')
        expect(page).to have_field('この記録に位置情報を残す', checked: true)
        latitude = find_field('word_chain_walk_step_latitude', type: 'hidden', visible: :all).value
        longitude = find_field('word_chain_walk_step_longitude', type: 'hidden', visible: :all).value

        uncheck 'この記録に位置情報を残す'
        check 'この記録に位置情報を残す'

        expect(find_field('word_chain_walk_step_latitude', type: 'hidden', visible: :all).value).to eq(latitude)
        expect(find_field('word_chain_walk_step_longitude', type: 'hidden', visible: :all).value).to eq(longitude)
      end
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario '位置情報の保存設定がバリデーションエラー後も維持されること' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)
      attach_file('word_chain_walk_step_image', Rails.root.join('spec/fixtures/files/480x320.png'), make_visible: true)

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_content('位置情報を取得できました')
        uncheck 'この記録に位置情報を残す'
        click_button '写真とことばを記録する'

        expect(page).to have_content('見つけたことばを入力してください')
        expect(page).to have_field('この記録に位置情報を残す', checked: false)
        expect(page).to have_field('word_chain_walk_step_latitude', type: 'hidden', disabled: true, visible: :all)
      end
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario 'モーダルを閉じて再度開くと位置情報の保存設定がリセットされること' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)
      attach_file('word_chain_walk_step_image', Rails.root.join('spec/fixtures/files/480x320.png'), make_visible: true)

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_content('位置情報を取得できました')
        uncheck 'この記録に位置情報を残す'
        click_button 'キャンセル'
      end

      attach_file('word_chain_walk_step_image', Rails.root.join('spec/fixtures/files/480x320.png'), make_visible: true)

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_content('位置情報を取得できました')
        expect(page).to have_field('この記録に位置情報を残す', checked: true)
        expect(page).to have_field('word_chain_walk_step_latitude', type: 'hidden', disabled: false, visible: :all)
      end
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end
end
