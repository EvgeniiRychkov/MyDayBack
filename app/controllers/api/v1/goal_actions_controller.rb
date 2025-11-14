class Api::V1::GoalActionsController < Api::BaseController
  before_action :authenticate_user!
  before_action :set_goal
  before_action :set_goal_action, only: [:show, :update, :destroy]

  def index
    @goal_actions = @goal.goal_actions.order(:created_at)
    render json: @goal_actions
  end

  def show
    render json: @goal_action
  end

  def create
    @goal_action = @goal.goal_actions.build(goal_action_params)
    
    if @goal_action.save
      render json: @goal_action, status: :created
    else
      render json: { errors: @goal_action.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    if @goal_action.update(goal_action_params)
      render json: @goal_action
    else
      render json: { errors: @goal_action.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @goal_action.destroy
    head :no_content
  end

  private

  def set_goal
    @goal = current_user.goals.find(params[:goal_id])
  end

  def set_goal_action
    @goal_action = @goal.goal_actions.find(params[:id])
  end

  def goal_action_params
    params.require(:goal_action).permit(:title, :url, :description)
  end
end


















