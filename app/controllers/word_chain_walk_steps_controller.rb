class WordChainWalkStepsController < ApplicationController
  before_action :set_word_chain_walk

  def show
    @word_chain_walk_step = @word_chain_walk.word_chain_walk_steps.find(params[:id])
    @back_path = if params[:from] == "map" && @word_chain_walk.finished? &&
                    @word_chain_walk_step.latitude.present? && @word_chain_walk_step.longitude.present?
      map_word_chain_walk_path(@word_chain_walk, selected_step: @word_chain_walk_step.id)
    else
      word_chain_walk_path(@word_chain_walk)
    end
  end

  def create
    attributes = word_chain_walk_step_params
    @word_chain_walk_step = @word_chain_walk.word_chain_walk_steps.build(attributes)
    uploaded_image = attributes[:image]

    unless @word_chain_walk_step.valid?
      respond_to do |format|
        format.turbo_stream do
          render :create_error, status: :unprocessable_entity
        end
        format.html do
          @word_chain_walk_steps = @word_chain_walk.word_chain_walk_steps.includes(image_attachment: :blob).order(id: :desc)
          @locations = @word_chain_walk.word_chain_walk_steps.where.not(latitude: nil, longitude: nil).order(id: :desc).pluck(:latitude, :longitude)
          render "word_chain_walks/show", status: :unprocessable_entity
        end
      end
      return
    end

    begin
      processed_image = ImageMetadataRemover.new(uploaded_image).call
    rescue Vips::Error
      @word_chain_walk_step.errors.add(:image, "画像を処理できませんでした")
      respond_to do |format|
        format.turbo_stream do
          render :create_error, status: :unprocessable_entity
        end
        format.html do
          @word_chain_walk_steps = @word_chain_walk.word_chain_walk_steps.with_attached_image.order(id: :desc)
          @locations = @word_chain_walk.word_chain_walk_steps.where.not(latitude: nil, longitude: nil).order(id: :desc).pluck(:latitude, :longitude)
          render "word_chain_walks/show", status: :unprocessable_entity
        end
      end
      return
    end

    processed_file = processed_image[:io]

    begin
      @word_chain_walk_step.image = processed_image

      unless @word_chain_walk_step.save
        respond_to do |format|
          format.turbo_stream do
            render :create_error, status: :unprocessable_entity
          end
          format.html do
            @word_chain_walk_steps = @word_chain_walk.word_chain_walk_steps.with_attached_image.order(id: :desc)
            @locations = @word_chain_walk.word_chain_walk_steps.where.not(latitude: nil, longitude: nil).order(id: :desc).pluck(:latitude, :longitude)
            render "word_chain_walks/show", status: :unprocessable_entity
          end
        end
        return
      end
    ensure
      processed_file.close!
    end

    if @word_chain_walk_step.normalize_last_char == "ん"
      @word_chain_walk.finish
      redirect_to word_chain_walk_completion_path(@word_chain_walk), notice: "しりとり散歩が完了しました。", status: :see_other
    else
      respond_to do |format|
        flash.now.notice = "ことばを記録しました。"
        @word_chain_walk_steps = @word_chain_walk.word_chain_walk_steps

        format.turbo_stream
        format.html do
          redirect_to word_chain_walk_path(@word_chain_walk), notice: "ことばを記録しました。", status: :see_other
        end
      end
    end
  end

  def destroy_latest
    if @word_chain_walk.finished?
      redirect_to word_chain_walk_path(@word_chain_walk),
                  alert: "完了済みの散歩の記録は削除できません。",
                  status: :see_other
      return
    end

    @word_chain_walk.latest_step&.destroy!

    redirect_to word_chain_walk_path(@word_chain_walk),
                notice: "直前の記録を削除しました。",
                status: :see_other
  end

  def edit
    @word_chain_walk_step = @word_chain_walk.word_chain_walk_steps.find(params[:id])
  end

  def update
    @word_chain_walk_step = @word_chain_walk.word_chain_walk_steps.find(params[:id])
    if @word_chain_walk_step.update(memo_params)
      redirect_to word_chain_walk_word_chain_walk_step_path(@word_chain_walk, @word_chain_walk_step), notice: "メモを更新しました", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_word_chain_walk
    @word_chain_walk = current_user.word_chain_walks.find(params[:word_chain_walk_id])
  end

  def word_chain_walk_step_params
    params.require(:word_chain_walk_step).permit(:word, :memo, :image, :latitude, :longitude)
  end

  def memo_params
    params.require(:word_chain_walk_step).permit(:memo)
  end
end
