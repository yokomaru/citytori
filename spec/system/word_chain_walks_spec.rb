require 'rails_helper'

RSpec.describe 'WordChainWalks', type: :system do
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

  scenario '位置情報を取得できた場合は記録できること' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_content('位置情報を取得できました')
        fill_in '見つけたことば', with: 'りんご'
        click_button '写真とことばを記録する'
      end

      expect(page).to have_no_css('dialog[data-modal-target="modal"][open]')
      expect(word_chain_walk.word_chain_walk_steps.count).to eq(1)
      latest_step = word_chain_walk.word_chain_walk_steps.reload.last
      expect(latest_step).to have_attributes(latitude: 35.6586, longitude: 139.7454)
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario '位置情報の保存設定を外すと位置情報なしで記録できること' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_content('位置情報を取得できました')
        uncheck 'この記録に位置情報を残す'
        fill_in '見つけたことば', with: 'りんご'
        click_button '写真とことばを記録する'
      end

      expect(page).to have_no_css('dialog[data-modal-target="modal"][open]')
      latest_step = word_chain_walk.word_chain_walk_steps.reload.last
      expect(latest_step).to have_attributes(latitude: nil, longitude: nil)
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario '位置情報を取得できなかった場合でも記録できること' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    begin
      set_failure_browser_geolocation

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_content('位置情報なしで記録します。')
        fill_in '見つけたことば', with: 'りんご'
        click_button '写真とことばを記録する'
      end

      expect(page).to have_no_css('dialog[data-modal-target="modal"][open]')
      expect(word_chain_walk.word_chain_walk_steps.count).to eq(1)
      latest_step = word_chain_walk.word_chain_walk_steps.reload.last
      expect(latest_step).to have_attributes(latitude: nil, longitude: nil)
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario 'モーダルからステップを登録できること' do
    log_in(user)

    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      expect(page).to have_css('dialog[data-modal-target="modal"][open]')

      fill_in '見つけたことば', with: 'りんご'
      fill_in 'メモ', with: 'メモ'

      expect(page).to have_content('位置情報を取得できました')
      click_button '写真とことばを記録する'

      within '#latest_step' do
        expect(page).to have_content('りんご')
      end

      expect(page).to have_css(
        '#word_chain_walk_target',
        text: 'こ'
      )

      expect(page).to have_css(
        '#steps_count',
        text: '2個目'
      )

      expect(page).to have_no_css('dialog[data-modal-target="modal"][open]')
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario '登録失敗時、エラーの表示がモーダル内で確認できること' do
    log_in(user)

    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      expect(page).to have_content('位置情報を取得できました')

      click_button '写真とことばを記録する'

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_content("見つけたことばを入力してください")
      end
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario 'モーダルを閉じて再度開くと入力内容がリセットされる' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    attach_file(
      'word_chain_walk_step_image',
      Rails.root.join('spec/fixtures/files/480x320.png'),
      make_visible: true
    )

    fill_in '見つけたことば', with: 'りんご'
    fill_in 'メモ', with: 'メモ'

    click_button 'キャンセル'

    attach_file(
      'word_chain_walk_step_image',
      Rails.root.join('spec/fixtures/files/480x320.png'),
      make_visible: true
    )

    within 'dialog[data-modal-target="modal"][open]' do
      expect(find_field('見つけたことば').value).to be_blank
      expect(find_field('メモ').value).to be_blank
    end
  end

  scenario 'Escキーでモーダルを閉じて再度開くと入力内容がリセットされる' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    attach_file(
      'word_chain_walk_step_image',
      Rails.root.join('spec/fixtures/files/480x320.png'),
      make_visible: true
    )

    fill_in '見つけたことば', with: 'りんご'
    fill_in 'メモ', with: 'メモ'

    find_field('見つけたことば').send_keys(:escape)
    expect(page).to have_no_css('dialog[data-modal-target="modal"][open]')

    attach_file(
      'word_chain_walk_step_image',
      Rails.root.join('spec/fixtures/files/480x320.png'),
      make_visible: true
    )

    within 'dialog[data-modal-target="modal"][open]' do
      expect(find_field('見つけたことば').value).to be_blank
      expect(find_field('メモ').value).to be_blank
    end
  end

  scenario 'モーダルを閉じて再度開くとエラー表示がリセットされる' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      expect(page).to have_content('位置情報を取得できました')

      click_button '写真とことばを記録する'

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_css('#error_explanation')
      end

      click_button 'キャンセル'

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_no_css('#error_explanation')
      end
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario 'モーダルを閉じると画像プレビューがリセットされる' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    attach_file(
      'word_chain_walk_step_image',
      Rails.root.join('spec/fixtures/files/480x320.png'),
      make_visible: true
    )

    within 'dialog[data-modal-target="modal"][open]' do
      expect(page).to have_css('[data-previews-target="image"][src^="blob:"]')
    end

    click_button 'キャンセル'

    expect(page).to have_field('word_chain_walk_step_image', type: 'file', with: '', visible: :all)

    expect(page).to have_css(
      '[data-previews-target="preview"].hidden',
      visible: :all
    )

    expect(page).to have_css('[data-previews-target="image"][src=""]', visible: :all)
  end

  scenario 'モーダルを再度開くと位置情報を再取得する' do
    log_in(user)
    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_field('word_chain_walk_step_latitude', with: '35.6586', type: 'hidden')
        expect(page).to have_field('word_chain_walk_step_longitude', with: '139.7454', type: 'hidden')
        expect(page).to have_content('位置情報を取得できました')
      end

      click_button 'キャンセル'

      set_browser_geolocation(34.6525, 135.5063)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_field('word_chain_walk_step_latitude', with: '34.6525', type: 'hidden')
        expect(page).to have_field('word_chain_walk_step_longitude', with: '135.5063', type: 'hidden')
        expect(page).to have_content('位置情報を取得できました')
      end
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario 'んで終わる単語を登録した場合、confirmにyesと答えると散歩が終了すること' do
    log_in(user)

    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      expect(page).to have_content('位置情報を取得できました')

      expect(page).to have_css(
        'dialog[data-modal-target="modal"][open]'
      )

      fill_in '見つけたことば', with: 'りんーー'

      accept_confirm('「ん」で終わることばです。この記録を保存して、散歩をおしまいにしますか？') do
        click_button '写真とことばを記録する'
      end

      expect(page).to have_content('しりとり散歩が完了しました')
      expect(word_chain_walk.reload.finished?).to be true
      expect(word_chain_walk.word_chain_walk_steps.count).to eq(1)
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end

  scenario 'んで終わる単語を登録した場合、confirmにnoと答えると散歩が終了しないこと' do
    log_in(user)

    visit word_chain_walk_path(word_chain_walk)

    begin
      set_browser_geolocation(35.6586, 139.7454)

      attach_file(
        'word_chain_walk_step_image',
        Rails.root.join('spec/fixtures/files/480x320.png'),
        make_visible: true
      )

      expect(page).to have_content('位置情報を取得できました')

      expect(page).to have_css(
        'dialog[data-modal-target="modal"][open]'
      )

      fill_in '見つけたことば', with: 'りんーー'

      dismiss_confirm('「ん」で終わることばです。この記録を保存して、散歩をおしまいにしますか？') do
        click_button '写真とことばを記録する'
      end

      within 'dialog[data-modal-target="modal"][open]' do
        expect(page).to have_content('から始まることば')
      end

      expect(word_chain_walk.reload.finished?).to be false
      expect(word_chain_walk.word_chain_walk_steps.count).to eq(0)
    ensure
      page.driver.browser.execute_cdp('Emulation.clearGeolocationOverride')
    end
  end
end
