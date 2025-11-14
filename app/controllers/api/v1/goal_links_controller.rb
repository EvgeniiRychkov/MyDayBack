class Api::V1::GoalLinksController < Api::BaseController
  before_action :authenticate_user!
  before_action :set_goal
  before_action :set_goal_link, only: [:show, :update, :destroy]

  def index
    @goal_links = @goal.goal_links.order(:created_at)
    render json: @goal_links
  end

  def show
    render json: @goal_link
  end

  def create
    @goal_link = @goal.goal_links.build(goal_link_params)
    
    if @goal_link.save
      render json: @goal_link, status: :created
    else
      render json: { errors: @goal_link.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    if @goal_link.update(goal_link_params)
      render json: @goal_link
    else
      render json: { errors: @goal_link.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @goal_link.destroy
    head :no_content
  end

  private

  def set_goal
    @goal = current_user.goals.find(params[:goal_id])
  end

  def set_goal_link
    @goal_link = @goal.goal_links.find(params[:id])
  end

  def goal_link_params
    params.require(:goal_link).permit(:title, :url, :description)
  end
end


















