class WordChainWalkSteps::LocationsController < ApplicationController
  def destroy
    word_chain_walk = current_user.word_chain_walks.find(params[:word_chain_walk_id])
    word_chain_walk_step = word_chain_walk.word_chain_walk_steps.find(params[:word_chain_walk_step_id])

    word_chain_walk_step.update!(latitude: nil, longitude: nil)

    redirect_to word_chain_walk_word_chain_walk_step_path(word_chain_walk, word_chain_walk_step),
                notice: "位置情報を削除しました。",
                status: :see_other
  end
end
